import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/design.dart';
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
    final radius = BorderRadius.circular(AppRadius.card);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: radius,
          border: Border.all(color: AppColors.line),
          boxShadow: AppShadows.soft,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: order.id)),
                );
              },
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Avatar(name: cust?.name ?? '?', size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cust?.name ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(order.no, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                                ],
                              ),
                            ),
                            if (order.category == OrderCategory.urgent)
                              const Padding(
                                padding: EdgeInsetsDirectional.only(end: 6),
                                child: Icon(Icons.bolt, color: AppColors.goldDeep, size: 20),
                              ),
                            StatusChip(order.status),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.event, size: 16, color: overdue ? kRed : kGrey),
                            const SizedBox(width: 5),
                            Text(
                              dateText(order.dueDate, context.lang),
                              style: TextStyle(
                                fontSize: 13,
                                color: overdue ? kRed : kGrey,
                                fontWeight: overdue ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                            if (overdue)
                              Text(
                                '  \u00b7  ${context.tr('overdue')}',
                                style: const TextStyle(color: kRed, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${context.tr('total')}: ${pkr(order.total)}',
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ),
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
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: 5,
                    child: ColoredBox(color: statusColor(order.status)),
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected ? AppGradients.emerald : null,
          color: selected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(30),
          border: selected ? null : Border.all(color: AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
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
                    child: _FilterPill(
                      label: context.tr(f),
                      selected: filter == f,
                      onTap: () => setState(() => filter = f),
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
