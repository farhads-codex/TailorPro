import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../ai/demo_assistant.dart';
import '../core/design.dart';
import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'order_form_screen.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final List<ChatMsg> msgs = <ChatMsg>[];
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  static const List<String> _examples = [
    'Ahmed ka kitna paisa baqi hai?',
    'Kal kin customers ke kapray ready karne hain?',
    'Ali ne 2000 rupay cash diye hain, payment record karo',
    'Ahmed ki purani measurements dikhao',
    'Show overdue orders',
    'کل کون سے کپڑے تیار کرنے ہیں؟',
    'Ali ke liye naya order bana do',
    'Kul kitna udhaar baqi hai?',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final app = context.read<AppState>();
    final store = context.read<DemoStore>();
    setState(() {
      msgs.add(ChatMsg(fromUser: true, text: t));
      msgs.addAll(DemoAssistant.reply(t, store, app.tr));
    });
    _ctrl.clear();
    Future<void>.delayed(const Duration(milliseconds: 80), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('assistant')),
        actions: [
          IconButton(
            tooltip: context.tr('clear'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => setState(() => msgs.clear()),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.goldSoft,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.goldDeep),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(context.tr('assistant_demo_note'), style: const TextStyle(fontSize: 12, color: AppColors.goldDeep)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                if (msgs.isEmpty) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.emerald),
                      child: const Icon(Icons.auto_awesome, color: AppColors.goldLight, size: 32),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.tr('assistant_welcome'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in _examples) ActionChip(label: Text(e), onPressed: () => _send(e)),
                    ],
                  ),
                ],
                for (final m in msgs) _Bubble(msg: m, onChip: _send),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Color(0x14053B2E), blurRadius: 20, offset: Offset(0, -4))],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.goldSoft,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: context.tr('voice'),
                        onPressed: () => snack(context, context.trNow('voice_later')),
                        icon: const Icon(Icons.mic, color: AppColors.goldDeep),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        textInputAction: TextInputAction.send,
                        decoration: dec(context.tr('type_command')),
                        onSubmitted: _send,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.emerald700,
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: () => _send(_ctrl.text),
                        icon: const Icon(Icons.send, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMsg msg;
  final void Function(String) onChip;
  const _Bubble({required this.msg, required this.onChip});

  @override
  Widget build(BuildContext context) {
    if (msg.fromUser) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          decoration: BoxDecoration(
            gradient: AppGradients.emerald,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(msg.text, style: const TextStyle(color: Colors.white, fontSize: 15)),
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.92),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.title.isNotEmpty)
              Text(msg.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            if (msg.text.isNotEmpty) Text(msg.text),
            for (final l in msg.lines)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(l)),
            if (msg.draft != null) _DraftCard(draft: msg.draft!),
            if (msg.openOrderFor != null) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => OrderFormScreen(customer: msg.openOrderFor)),
                  );
                },
                icon: const Icon(Icons.open_in_new),
                label: Text(context.tr('ai_open_order_form')),
              ),
            ],
            if (msg.chips.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final c in msg.chips) ActionChip(label: Text(c.label), onPressed: () => onChip(c.send)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Confirmation card: nothing is saved until the tailor taps Confirm. The amount stays editable because
/// speech recognition often loses numbers (seen in the Day 3 phone test).
class _DraftCard extends StatefulWidget {
  final PaymentDraft draft;
  const _DraftCard({required this.draft});

  @override
  State<_DraftCard> createState() => _DraftCardState();
}

class _DraftCardState extends State<_DraftCard> {
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: '${widget.draft.amount}');
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final d = widget.draft;
    final newAmt = int.tryParse(_amount.text.trim()) ?? 0;
    final after = store.customerBalance(d.customer.id) - newAmt;

    if (d.state != 'pending') {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          d.state == 'confirmed' ? '✔ ${context.tr('payment_saved')}' : '✖ ${context.tr('cancelled')}',
          style: TextStyle(fontWeight: FontWeight.w700, color: d.state == 'confirmed' ? kGreen : kRed),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        InfoRow(context.tr('customer'), d.customer.name),
        InfoRow(context.tr('for_order'), d.order?.no ?? context.tr('no_specific_order')),
        const SizedBox(height: 6),
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: dec(context.tr('amount'), prefix: 'Rs '),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        SegmentedButton<PayMethod>(
          segments: [
            for (final m in PayMethod.values)
              ButtonSegment<PayMethod>(value: m, label: Text(context.tr(methodKey(m)), style: const TextStyle(fontSize: 12))),
          ],
          selected: {d.method},
          onSelectionChanged: (s) => setState(() => d.method = s.first),
        ),
        const SizedBox(height: 8),
        Text('${context.tr('balance_after')}: ${balanceText(context, after)}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        if (d.method != PayMethod.cash)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(context.tr('txn_later_note'), style: const TextStyle(color: kGrey, fontSize: 12)),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => d.state = 'cancelled'),
                child: Text(context.tr('cancel')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: newAmt <= 0
                    ? null
                    : () {
                        store.addPayment(
                          customer: d.customer,
                          order: d.order,
                          amount: newAmt,
                          method: d.method,
                          txnRef: d.method == PayMethod.cash ? '' : 'via assistant',
                        );
                        setState(() => d.state = 'confirmed');
                      },
                child: Text(context.tr('confirm')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
