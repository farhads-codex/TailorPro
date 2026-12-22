import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/garments.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'payment_form_screen.dart';

class OrderDetailScreen extends StatelessWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  OrderStatus? _next(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return OrderStatus.inProgress;
      case OrderStatus.inProgress:
        return OrderStatus.ready;
      case OrderStatus.ready:
        return OrderStatus.collected;
      default:
        return null;
    }
  }

  String _nextKey(OrderStatus s) {
    switch (s) {
      case OrderStatus.inProgress:
        return 'mark_in_progress';
      case OrderStatus.ready:
        return 'mark_ready';
      default:
        return 'mark_collected';
    }
  }

  Future<void> _cancel(BuildContext context, DemoStore store, Order o) async {
    final paid = store.orderPaid(o.id);
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('cancel_order')),
        content: Text(paid > 0
            ? '${ctx.tr('cancel_paid_info')} ${pkr(paid)}.\n${ctx.tr('cancel_choose')}'
            : ctx.tr('cancel_no_payment')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('back'))),
          if (paid > 0) ...[
            OutlinedButton(onPressed: () => Navigator.pop(ctx, 'credit'), child: Text(ctx.tr('keep_credit'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, 'refund'), child: Text(ctx.tr('record_refund'))),
          ] else
            FilledButton(onPressed: () => Navigator.pop(ctx, 'credit'), child: Text(ctx.tr('cancel_order'))),
        ],
      ),
    );
    if (choice != null) {
      store.cancelOrder(o, refund: choice == 'refund');
    }
  }

  String _message(BuildContext context, DemoStore store, Order o, Customer c, String type) {
    final ur = context.read<AppState>().isUrdu;
    final bal = pkr(store.orderBalance(o));
    if (ur) {
      switch (type) {
        case 'created':
          return 'السلام علیکم ${c.name}، آپ کا آرڈر ${o.no} موصول ہو گیا ہے۔ تیاری کی تاریخ ${dateText(o.dueDate, 'ur')}۔ کل رقم ${pkr(o.total)}۔ شکریہ';
        case 'payment':
          return 'السلام علیکم ${c.name}، آپ کی ادائیگی موصول ہو گئی۔ آرڈر ${o.no} کی باقی رقم $bal۔ شکریہ';
        default:
          return 'السلام علیکم ${c.name}، آپ کا آرڈر ${o.no} تیار ہے۔ باقی رقم $bal۔ تشریف لا کر لے جائیں۔ شکریہ';
      }
    }
    switch (type) {
      case 'created':
        return 'Assalam o Alaikum ${c.name}, aap ka order ${o.no} mil gaya hai. Tayyari ki tareekh ${dateText(o.dueDate, 'en')}. Kul raqam ${pkr(o.total)}. Shukriya - TailorPro';
      case 'payment':
        return 'Assalam o Alaikum ${c.name}, aap ki payment mil gayi. Order ${o.no} ki baqi raqam $bal. Shukriya - TailorPro';
      default:
        return 'Assalam o Alaikum ${c.name}, aap ka order ${o.no} tayyar hai. Baqi raqam $bal. Tashreef la kar le jaen. Shukriya - TailorPro';
    }
  }

  void _showMessage(BuildContext context, DemoStore store, Order o, Customer c) {
    String type = o.status == OrderStatus.ready ? 'ready' : 'created';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setS) {
          final text = _message(ctx2, store, o, c, type);
          return AlertDialog(
            title: Text(ctx2.tr('customer_message')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in const ['created', 'payment', 'ready'])
                        ChoiceChip(
                          label: Text(ctx2.tr('msg_$t')),
                          selected: type == t,
                          onSelected: (_) => setS(() => type = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F3EA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(text),
                  ),
                  const SizedBox(height: 8),
                  Text(ctx2.tr('whatsapp_later'), style: const TextStyle(color: kGrey, fontSize: 12)),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: text));
                  snack(ctx2, ctx2.trNow('copied'));
                },
                child: Text(ctx2.tr('copy')),
              ),
              FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx2.tr('ok'))),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final o = store.orderById(orderId);
    if (o == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(context.tr('no_results'))));
    }
    final lang = context.lang;
    final cust = store.customerById(o.customerId);
    final paid = store.orderPaid(o.id);
    final bal = store.orderBalance(o);
    final pays = store.paymentsOfOrder(o.id);
    final next = _next(o.status);
    final cancelled = o.status == OrderStatus.cancelled;
    final overdue = store.isOverdue(o);

    return Scaffold(
      appBar: AppBar(title: Text(o.no), actions: [Padding(padding: const EdgeInsets.all(12), child: StatusChip(o.status))]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  InfoRow(context.tr('customer'), cust?.name ?? ''),
                  InfoRow(context.tr('category'), context.tr(categoryKey(o.category))),
                  InfoRow(context.tr('order_date'), dateText(o.orderDate, lang)),
                  InfoRow(context.tr('due_date'), dateText(o.dueDate, lang), valueColor: overdue ? kRed : null),
                  if (overdue) InfoRow('', context.tr('overdue'), valueColor: kRed),
                  if (o.cancelNote.isNotEmpty)
                    InfoRow(context.tr('cancelled'), context.tr(o.cancelNote == 'refund' ? 'refund_recorded' : 'kept_as_credit')),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('items')),
          for (final it in o.items)
            Card(
              child: ExpansionTile(
                title: Text(
                  '${lang == 'ur' ? garmentByKey(it.garmentKey).ur : garmentByKey(it.garmentKey).ru}  ×${it.qty}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${it.person.name}  ·  ${pkr(it.unitPrice)} ${context.tr('each')}'),
                trailing: Text(pkr(it.lineTotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(context.tr('measurement_snapshot'), style: const TextStyle(color: kGrey, fontSize: 12)),
                  ),
                  const SizedBox(height: 6),
                  if (it.values.isEmpty)
                    Align(alignment: AlignmentDirectional.centerStart, child: Text(context.tr('no_previous_measurement'))),
                  for (final f in garmentByKey(it.garmentKey).fields)
                    if (it.values.containsKey(f.key))
                      InfoRow(biLabel(f.ru, f.ur, lang), '${inchText(it.values[f.key]!)} ${context.tr('inch')}'),
                  InfoRow(context.tr('fit'), context.tr(it.fit == 'normal' ? 'normal_fit' : it.fit)),
                  InfoRow(context.tr('cloth'), context.tr(it.cloth == 'tailor' ? 'cloth_tailor' : 'cloth_customer')),
                  if (it.instructions.isNotEmpty) InfoRow(context.tr('instructions'), it.instructions),
                ],
              ),
            ),
          SectionTitle(context.tr('totals')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  InfoRow(context.tr('items_total'), pkr(o.itemsTotal)),
                  if (o.urgentCharge > 0) InfoRow(context.tr('urgent_charge'), '+ ${pkr(o.urgentCharge)}'),
                  if (o.discount > 0) InfoRow(context.tr('extended_discount'), '- ${pkr(o.discount)}'),
                  InfoRow(context.tr('total'), pkr(o.total)),
                  InfoRow(context.tr('paid'), pkr(paid), valueColor: kGreen),
                  if (!cancelled) InfoRow(context.tr('remaining'), pkr(bal), valueColor: balanceColor(bal)),
                ],
              ),
            ),
          ),
          if (pays.isNotEmpty) ...[
            SectionTitle(context.tr('payments')),
            for (final p in pays)
              Card(
                child: ListTile(
                  dense: true,
                  leading: Icon(p.amount < 0 ? Icons.undo : Icons.south_west, color: p.amount < 0 ? kRed : kGreen),
                  title: Text(p.amount < 0 ? '${context.tr('refund')} ${pkr(-p.amount)}' : pkr(p.amount)),
                  subtitle: Text('${p.receiptNo}  ·  ${context.tr(methodKey(p.method))}  ·  ${dateText(p.paidAt, lang)}'),
                ),
              ),
          ],
          const SizedBox(height: 16),
          if (next != null)
            FilledButton.icon(
              onPressed: () => store.setStatus(o, next),
              icon: const Icon(Icons.arrow_forward),
              label: Text(context.tr(_nextKey(next))),
            ),
          const SizedBox(height: 8),
          if (!cancelled && cust != null)
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => PaymentFormScreen(customer: cust, order: o)),
                );
              },
              icon: const Icon(Icons.payments_outlined),
              label: Text(context.tr('add_payment')),
            ),
          const SizedBox(height: 8),
          if (cust != null)
            OutlinedButton.icon(
              onPressed: () => _showMessage(context, store, o, cust),
              icon: const Icon(Icons.chat_outlined),
              label: Text(context.tr('customer_message')),
            ),
          const SizedBox(height: 8),
          if (o.status != OrderStatus.collected && !cancelled)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: kRed),
              onPressed: () => _cancel(context, store, o),
              icon: const Icon(Icons.cancel_outlined),
              label: Text(context.tr('cancel_order')),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
