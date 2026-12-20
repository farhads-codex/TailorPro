import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editNumber(BuildContext context, String title, int current, void Function(int) onSave) async {
    final c = TextEditingController(text: '$current');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: dec(ctx.tr('amount'), prefix: 'Rs '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('save'))),
        ],
      ),
    );
    if (ok == true) onSave(int.tryParse(c.text.trim()) ?? current);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionTitle(context.tr('language')),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment<String>(value: 'en', label: Text('English')),
              ButtonSegment<String>(value: 'ur', label: Text('اردو')),
            ],
            selected: {app.lang},
            onSelectionChanged: (s) => context.read<AppState>().setLang(s.first),
          ),
          SectionTitle(context.tr('pricing_rules')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.bolt),
                  title: Text(context.tr('urgent_charge')),
                  trailing: Text(pkr(app.urgentCharge), style: const TextStyle(fontWeight: FontWeight.w800)),
                  onTap: () => _editNumber(context, context.tr('urgent_charge'), app.urgentCharge,
                      (v) => context.read<AppState>().setUrgentCharge(v)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.timelapse),
                  title: Text(context.tr('extended_discount')),
                  trailing: Text(pkr(app.extendedDiscount), style: const TextStyle(fontWeight: FontWeight.w800)),
                  onTap: () => _editNumber(context, context.tr('extended_discount'), app.extendedDiscount,
                      (v) => context.read<AppState>().setExtendedDiscount(v)),
                ),
              ],
            ),
          ),
          SectionTitle(context.tr('security')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('auto_lock')),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final s in const [30, 60, 300, 0])
                        ChoiceChip(
                          label: Text(s == 0 ? context.tr('never') : (s < 60 ? '$s s' : '${s ~/ 60} min')),
                          selected: app.lockSeconds == s,
                          onSelected: (_) => context.read<AppState>().setLockSeconds(s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.read<AppState>().lock(),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(context.tr('lock_now')),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('backup')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InfoRow(context.tr('last_backup'), context.tr('never')),
                  const SizedBox(height: 6),
                  Text(context.tr('backup_later'), style: const TextStyle(color: kGrey, fontSize: 12)),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: Text(context.tr('backup_now')),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('about')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TailorPro 0.2.0 (premium interface build)', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(context.tr('demo_note')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
