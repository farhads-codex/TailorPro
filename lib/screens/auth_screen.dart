import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_widgets.dart';
import '../core/design.dart';
import '../security/firebase_auth_client.dart';
import '../security/security_controller.dart';
import '../state/app_state.dart';

/// First screen on a new phone: create the account (or sign in to an existing one).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool createMode = true;
  final _email = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  String error = '';
  String info = '';
  bool hidePw = true;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  bool _validEmail(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

  Future<void> _submit() async {
    final app = context.read<AppState>();
    final sec = context.read<SecurityController>();
    setState(() {
      error = '';
      info = '';
    });
    if (!_validEmail(_email.text)) {
      setState(() => error = app.tr('err_INVALID_EMAIL'));
      return;
    }
    if (_pw.text.length < 8) {
      setState(() => error = app.tr('err_WEAK_PASSWORD'));
      return;
    }
    if (createMode && _pw.text != _pw2.text) {
      setState(() => error = app.tr('passwords_mismatch'));
      return;
    }
    try {
      if (createMode) {
        await sec.createAccount(_email.text, _pw.text);
      } else {
        await sec.signInExisting(_email.text, _pw.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = authErrorText(app, e.code));
    }
  }

  Future<void> _forgotPassword() async {
    final app = context.read<AppState>();
    final sec = context.read<SecurityController>();
    if (!_validEmail(_email.text)) {
      setState(() {
        error = app.tr('err_INVALID_EMAIL');
        info = '';
      });
      return;
    }
    try {
      await sec.sendPasswordReset(_email.text);
      if (mounted) {
        setState(() {
          error = '';
          info = app.tr('reset_sent');
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = authErrorText(app, e.code));
    }
  }

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: selected ? AppGradients.emerald : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : AppColors.inkSoft),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final sec = context.watch<SecurityController>();
    final configured = context.read<SecurityController>().auth.configured;
    return Scaffold(
      backgroundColor: AppColors.emerald950,
      body: EmeraldBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LangPill(lang: app.lang, onChanged: (l) => context.read<AppState>().setLang(l)),
                  const SizedBox(height: 18),
                  const GoldLogo(size: 68),
                  const SizedBox(height: 10),
                  Text(
                    app.tr('auth_welcome'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'CrimsonPro', fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    app.tr('auth_sub'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.goldLight, fontSize: 13.5),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: AppShadows.lifted,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: AppColors.ivory, borderRadius: BorderRadius.circular(18)),
                          child: Row(
                            children: [
                              _tab(app.tr('create_account'), createMode, () => setState(() {
                                    createMode = true;
                                    error = '';
                                    info = '';
                                  })),
                              _tab(app.tr('sign_in'), !createMode, () => setState(() {
                                    createMode = false;
                                    error = '';
                                    info = '';
                                  })),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: InputDecoration(labelText: app.tr('email'), prefixIcon: const Icon(Icons.mail_outline)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _pw,
                          obscureText: hidePw,
                          decoration: InputDecoration(
                            labelText: app.tr('password'),
                            helperText: createMode ? app.tr('pw_rule') : null,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(hidePw ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => hidePw = !hidePw),
                            ),
                          ),
                        ),
                        if (createMode) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pw2,
                            obscureText: hidePw,
                            decoration: InputDecoration(labelText: app.tr('confirm_password'), prefixIcon: const Icon(Icons.lock_outline)),
                          ),
                        ],
                        if (!createMode)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(onPressed: sec.busy ? null : _forgotPassword, child: Text(app.tr('forgot_password'))),
                          ),
                        if (!createMode)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(app.tr('signin_note'), style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                          ),
                        if (!configured)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(app.tr('no_cloud_key'), style: const TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w600)),
                          ),
                        if (error.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(error, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                          ),
                        if (info.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(info, style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
                          ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: sec.busy ? null : _submit,
                          child: sec.busy
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                              : Text(createMode ? app.tr('create_account') : app.tr('sign_in')),
                        ),
                      ],
                    ),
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
