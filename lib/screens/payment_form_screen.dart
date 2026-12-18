import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/models.dart';
import '../state/app_state.dart';

class PaymentFormScreen extends StatefulWidget {
  final Customer? customer;
  final Order? order;
  final int? presetAmount;
  final PayMethod? presetMethod;
  const PaymentFormScreen({
    super.key,
    this.customer,
    this.order,
    this.presetAmount,
    this.presetMethod,
  });

  @override
  State<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends State<PaymentFormScreen> {
  Customer? customer;
  Order? order;
  late PayMethod method;
  bool refund = false;
  final _amount = TextEditingController();
  final _ref = TextEditingController();
  String? amountError;
  String? refError;

  @override
  void initState() {
    super.initState();
    customer = widget.customer;
    order = widget.order;
    method = widget.presetMethod ?? PayMethod.cash;
    if (widget.presetAmount != null) _amount.text = '${widget.presetAmount}';
  }

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    super.dispose();
  }

  Future<void> _showReceipt(Payment p, Customer c, DemoStore store) async {
    final lang = context.read<AppState>().lang;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('receipt')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoRow(ctx.tr('receipt_no'), p.receiptNo),
            InfoRow(ctx.tr('customer'), c.name),
            InfoRow(ctx.tr('amount'), p.amount < 0 ? '${ctx.tr('refund')} ${pkr(-p.amount)}' : pkr(p.amount)),
            InfoRow(ctx.tr('method'), ctx.tr(methodKey(p.method))),
            if (p.txnRef.isNotEmpty) InfoRow(ctx.tr('txn_ref'), p.txnRef),
            InfoRow(ctx.tr('date'), dateText(p.paidAt, lang)),
            InfoRow(ctx.tr('balance'), balanceText(ctx, store.customerBalance(c.id))),
            const SizedBox(height: 8),
            Text(ctx.tr('pdf_later'), style: const TextStyle(color: kGrey, fontSize: 12)),
          ],
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('ok')))],
      ),
    );
  }

  Future<void> _save() async {
    final app = context.read<AppState>();
    final store = context.read<DemoStore>();
    final c = customer;
    if (c == null) {
      snack(context, app.tr('select_customer_first'));
      return;
    }
    final amt = int.tryParse(_amount.text.trim()) ?? 0;
    String? ae;
    String? re;
    if (amt <= 0) ae = app.tr('enter_amount');
    if (method != PayMethod.cash && _ref.text.trim().isEmpty) re = app.tr('txn_required');
    if (ae != null || re != null) {
      setState(() {
        amountError = ae;
        refError = re;
      });
      return;
    }
    final p = store.addPayment(
      customer: c,
      order: order,
      amount: refund ? -amt : amt,
      method: method,
      txnRef: _ref.text.trim(),
    );
    await _showReceipt(p, c, store);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final c = customer;
    final openOrders = c == null
        ? <Order>[]
        : store.ordersOf(c.id).where((o) => o.status != OrderStatus.cancelled).toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('add_payment'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(c?.name ?? context.tr('select_customer')),
              subtitle: c == null ? null : Text('${context.tr('balance')}: ${balanceText(context, store.customerBalance(c.id))}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final x = await pickCustomer(context);
                if (x != null) {
                  setState(() {
                    customer = x;
                    order = null;
                  });
                }
              },
            ),
          ),
          if (c != null) ...[
            SectionTitle(context.tr('for_order')),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text(context.tr('no_specific_order')),
                  selected: order == null,
                  onSelected: (_) => setState(() => order = null),
                ),
                for (final o in openOrders)
                  ChoiceChip(
                    label: Text('${o.no}  ·  ${pkr(store.orderBalance(o))}'),
                    selected: order?.id == o.id,
                    onSelected: (_) => setState(() => order = o),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: dec(context.tr('amount'), prefix: 'Rs ').copyWith(errorText: amountError),
            onChanged: (_) {
              if (amountError != null) setState(() => amountError = null);
            },
          ),
          const SizedBox(height: 14),
          SegmentedButton<PayMethod>(
            segments: [
              for (final m in PayMethod.values)
                ButtonSegment<PayMethod>(value: m, label: Text(context.tr(methodKey(m)))),
            ],
            selected: {method},
            onSelectionChanged: (s) => setState(() => method = s.first),
          ),
          if (method != PayMethod.cash) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _ref,
              decoration: dec(context.tr('txn_ref')).copyWith(errorText: refError),
              onChanged: (_) {
                if (refError != null) setState(() => refError = null);
              },
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('this_is_refund')),
            value: refund,
            onChanged: (v) => setState(() => refund = v),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: Text(context.tr('save_payment')),
          ),
        ],
      ),
    );
  }
}
