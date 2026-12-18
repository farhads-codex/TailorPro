import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/garments.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'measurement_screen.dart';
import 'order_form_screen.dart';
import 'orders_screen.dart';
import 'payment_form_screen.dart';

class CustomerDetailScreen extends StatelessWidget {
  final int customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  Future<void> _addPerson(BuildContext context, Customer c) async {
    final name = TextEditingController();
    final rel = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('add_person')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: dec(ctx.tr('name'))),
            const SizedBox(height: 12),
            TextField(controller: rel, decoration: dec(ctx.tr('relation'), hint: 'son / brother')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('save'))),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty && context.mounted) {
      context.read<DemoStore>().addPerson(c, name.text.trim(), rel.text.trim().isEmpty ? 'family' : rel.text.trim());
    }
  }

  Future<void> _delete(BuildContext context, Customer c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('delete_customer')),
        content: Text(ctx.tr('delete_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('delete'))),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<DemoStore>().deleteCustomer(c);
      snack(context, context.trNow('moved_to_bin'));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final c = store.customerById(customerId);
    if (c == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(context.tr('no_results'))));
    }
    final bal = store.customerBalance(c.id);
    final orders = store.ordersOf(c.id);
    final pays = store.paymentsOf(c.id);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(c.name),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: context.tr('orders')),
              Tab(text: context.tr('measurements')),
              Tab(text: context.tr('payments')),
              Tab(text: context.tr('info')),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: balanceColor(bal).withAlpha(22),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${context.tr('balance')}: ${balanceText(context, bal)}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: balanceColor(bal))),
                  ),
                  Text(c.code, style: const TextStyle(color: kGrey)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => OrderFormScreen(customer: c)),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: Text(context.tr('new_order')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => PaymentFormScreen(customer: c)),
                        );
                      },
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(context.tr('add_payment')),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // ---- orders ----
                  orders.isEmpty
                      ? Center(child: Text(context.tr('no_orders')))
                      : ListView(
                          padding: const EdgeInsets.all(12),
                          children: [for (final o in orders) OrderTile(order: o)],
                        ),
                  // ---- measurements ----
                  ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final p in c.persons) _PersonMeasurements(customer: c, person: p),
                      OutlinedButton.icon(
                        onPressed: () => _addPerson(context, c),
                        icon: const Icon(Icons.person_add_alt),
                        label: Text(context.tr('add_person')),
                      ),
                    ],
                  ),
                  // ---- payments ----
                  pays.isEmpty
                      ? Center(child: Text(context.tr('no_payments')))
                      : ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            for (final p in pays)
                              Card(
                                child: ListTile(
                                  leading: Icon(
                                    p.amount < 0 ? Icons.undo : Icons.south_west,
                                    color: p.amount < 0 ? kRed : kGreen,
                                  ),
                                  title: Text(
                                    p.amount < 0 ? '${context.tr('refund')} ${pkr(-p.amount)}' : pkr(p.amount),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                      '${p.receiptNo}  ·  ${context.tr(methodKey(p.method))}  ·  ${dateText(p.paidAt, context.lang)}'),
                                ),
                              ),
                          ],
                        ),
                  // ---- info ----
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      InfoRow(context.tr('name'), c.name),
                      InfoRow(context.tr('phone'), c.phone.isEmpty ? '—' : c.phone),
                      InfoRow(context.tr('address'), c.address.isEmpty ? '—' : c.address),
                      InfoRow(context.tr('notes'), c.notes.isEmpty ? '—' : c.notes),
                      InfoRow(context.tr('customer_id'), c.code),
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: kRed),
                        onPressed: () => _delete(context, c),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(context.tr('delete_customer')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonMeasurements extends StatelessWidget {
  final Customer customer;
  final Person person;
  const _PersonMeasurements({required this.customer, required this.person});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final lang = context.lang;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${person.name}  (${person.relation})',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in kGarments)
                  ActionChip(
                    avatar: Icon(
                      store.latestMeasurement(person.id, g.key) == null ? Icons.add : Icons.straighten,
                      size: 18,
                    ),
                    label: Text(() {
                      final m = store.latestMeasurement(person.id, g.key);
                      final name = lang == 'ur' ? g.ur : g.ru;
                      return m == null ? name : '$name  v${m.version}  ${dateText(m.date, lang)}';
                    }()),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => MeasurementScreen(customer: customer, person: person, garmentKey: g.key),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
