import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/auth_widgets.dart';
import '../core/design.dart';
import '../core/format.dart';
import '../core/widgets.dart';
import '../security/firebase_auth_client.dart';
import '../security/security_controller.dart';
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

  Future<void> _resend(BuildContext context) async {
    final app = context.read<AppState>();
    final sec = context.read<SecurityController>();
    final msg = ScaffoldMessenger.of(context);
    try {
      await sec.resendVerificationEmail();
      msg.showSnackBar(SnackBar(content: Text(app.tr('verification_sent'))));
    } on AuthException catch (e) {
      msg.showSnackBar(SnackBar(content: Text(authErrorText(app, e.code))));
    }
  }

  Future<void> _checkEncryption(BuildContext context) async {
    final sec = context.read<SecurityController>();
    final app = context.read<AppState>();
    final h = await sec.databaseHealth();
    if (!context.mounted) return;
    final ok = h.fileExists && h.encryptedOnDisk;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('encryption')),
        content: Text('${ok ? app.tr('encryption_ok') : app.tr('encryption_bad')}\n'
            '${app.tr('tables_label')}: ${h.tables}  (views ${h.views}, triggers ${h.triggers})'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('ok')))],
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final app = context.read<AppState>();
    final sec = context.read<SecurityController>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('sign_out_erase')),
        content: Text(app.tr('sign_out_warn')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(app.tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('sign_out_erase')),
          ),
        ],
      ),
    );
    if (yes == true) await sec.signOutAndErase();
  }

  Future<void> _changePin(BuildContext context) async {
    final app = context.read<AppState>();
    final sec = context.read<SecurityController>();
    final oldC = TextEditingController();
    final newC = TextEditingController();
    String err = '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(app.tr('change_pin')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldC,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: app.tr('old_pin'), counterText: ''),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: newC,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: app.tr('new_pin'), helperText: '4-6', counterText: ''),
              ),
              if (err.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(err, style: const TextStyle(color: AppColors.danger)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('cancel'))),
            FilledButton(
              onPressed: () async {
                if (!SecurityController.validPin(newC.text)) {
                  setS(() => err = app.tr('err_BAD_PIN'));
                  return;
                }
                final ok = await sec.changePin(oldC.text, newC.text);
                if (!ctx.mounted) return;
                if (!ok) {
                  setS(() => err = app.tr('wrong_old_pin'));
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.tr('pin_changed'))));
              },
              child: Text(app.tr('save')),
            ),
          ],
        ),
      ),
    );
    oldC.dispose();
    newC.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final sec = context.watch<SecurityController>();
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
                          selected: sec.lockSeconds == s,
                          onSelected: (_) => context.read<SecurityController>().setLockSeconds(s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.read<SecurityController>().lock(),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(context.tr('lock_now')),
                  ),
                  const SizedBox(height: 6),
                  Text(context.tr('auto_lock_note'), style: const TextStyle(color: kGrey, fontSize: 12)),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _changePin(context),
                    icon: const Icon(Icons.pin_outlined),
                    label: Text(context.tr('change_pin')),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('account')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InfoRow(context.tr('email'), sec.email),
                  const SizedBox(height: 6),
                  InfoRow(
                    '',
                    sec.emailVerified == true ? context.tr('email_verified') : context.tr('email_not_verified'),
                  ),
                  const SizedBox(height: 6),
                  InfoRow('', sec.cloudKeySynced ? context.tr('cloud_key_ok') : context.tr('cloud_key_pending')),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => _resend(context),
                        child: Text(context.tr('resend_verification')),
                      ),
                      OutlinedButton(
                        onPressed: () => context.read<SecurityController>().checkEmailVerified(),
                        child: Text(context.tr('check_status')),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(context.tr('encryption'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () => _checkEncryption(context),
                    icon: const Icon(Icons.enhanced_encryption_outlined),
                    label: Text(context.tr('check_encryption')),
                  ),
                  const Divider(height: 24),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: () => _signOut(context),
                    icon: const Icon(Icons.logout),
                    label: Text(context.tr('sign_out_erase')),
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
