import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'order_detail_screen.dart';
import 'order_form_screen.dart';

class OrderTile extends StatelessWidget {
  final Order order;
  const OrderTile({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final cust = store.customerById(order.customerId);
    final overdue = store.isOverdue(order);
    final bal = store.orderBalance(order);
    final cancelled = order.status == OrderStatus.cancelled;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: order.id)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(order.no, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                  if (order.category == OrderCategory.urgent)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 6),
                      child: Icon(Icons.bolt, color: Color(0xFFEA580C), size: 20),
                    ),
                  StatusChip(order.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(cust?.name ?? '', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.event, size: 16, color: overdue ? kRed : kGrey),
                  const SizedBox(width: 4),
                  Text(
                    dateText(order.dueDate, context.lang),
                    style: TextStyle(color: overdue ? kRed : kGrey, fontWeight: overdue ? FontWeight.w700 : FontWeight.w400),
                  ),
                  if (overdue)
                    Text('  ·  ${context.tr('overdue')}', style: const TextStyle(color: kRed, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: Text('${context.tr('total')}: ${pkr(order.total)}')),
                  if (!cancelled)
                    Text(
                      '${context.tr('remaining')}: ${pkr(bal)}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: balanceColor(bal)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String filter = 'all';

  static const List<String> _filters = [
    'all',
    'pending',
    'in_progress',
    'ready',
    'overdue',
    'collected',
    'cancelled',
  ];

  bool _match(DemoStore store, Order o) {
    switch (filter) {
      case 'pending':
        return o.status == OrderStatus.pending;
      case 'in_progress':
        return o.status == OrderStatus.inProgress;
      case 'ready':
        return o.status == OrderStatus.ready;
      case 'overdue':
        return store.isOverdue(o);
      case 'collected':
        return o.status == OrderStatus.collected;
      case 'cancelled':
        return o.status == OrderStatus.cancelled;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final list = store.orders.where((o) => _match(store, o)).toList();
    list.sort((a, b) {
      final ao = store.isOpen(a) ? 0 : 1;
      final bo = store.isOpen(b) ? 0 : 1;
      if (ao != bo) return ao.compareTo(bo);
      return ao == 0 ? a.dueDate.compareTo(b.dueDate) : b.orderDate.compareTo(a.orderDate);
    });

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('orders'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const OrderFormScreen()));
        },
        icon: const Icon(Icons.add),
        label: Text(context.tr('new_order')),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final f in _filters)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(context.tr(f)),
                      selected: filter == f,
                      onSelected: (_) => setState(() => filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(context.tr('no_orders')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                    itemCount: list.length,
                    itemBuilder: (c, i) => OrderTile(order: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}
