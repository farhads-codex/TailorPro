import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'orders_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showDay(BuildContext context, DemoStore store, DateTime day) {
    final list = store.dueOn(day);
    if (list.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(dateText(day, ctx.lang), style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final o in list) OrderTile(order: o),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final lang = context.lang;
    final w = (MediaQuery.of(context).size.width - 32 - 12) / 2;
    final today = store.today;

    final soon = store.orders
        .where((o) => store.isOpen(o) && !o.dueDate.isAfter(today.add(const Duration(days: 7))))
        .toList();
    soon.sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('app_name')),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: context.tr('lock_now'),
            onPressed: () => context.read<AppState>().lock(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              StatCard(
                width: w,
                title: context.tr('total_customers'),
                value: '${store.totalCustomers}',
                icon: Icons.people_alt_outlined,
                color: const Color(0xFF0F766E),
              ),
              StatCard(
                width: w,
                title: context.tr('pending'),
                value: '${store.countStatus(OrderStatus.pending)}',
                icon: Icons.hourglass_empty,
                color: statusColor(OrderStatus.pending),
              ),
              StatCard(
                width: w,
                title: context.tr('in_progress'),
                value: '${store.countStatus(OrderStatus.inProgress)}',
                icon: Icons.content_cut,
                color: statusColor(OrderStatus.inProgress),
              ),
              StatCard(
                width: w,
                title: context.tr('ready'),
                value: '${store.countStatus(OrderStatus.ready)}',
                icon: Icons.check_circle_outline,
                color: statusColor(OrderStatus.ready),
              ),
              StatCard(
                width: w,
                title: context.tr('urgent'),
                value: '${store.urgentOpen}',
                icon: Icons.bolt,
                color: const Color(0xFFEA580C),
              ),
              StatCard(
                width: w,
                title: context.tr('overdue'),
                value: '${store.overdueCount}',
                icon: Icons.warning_amber_rounded,
                color: kRed,
              ),
              StatCard(
                width: w,
                title: context.tr('due_today'),
                value: '${store.dueTodayCount}',
                icon: Icons.today,
                color: const Color(0xFF7C3AED),
              ),
              StatCard(
                width: w,
                title: context.tr('due_next7'),
                value: '${store.dueNext7Count}',
                icon: Icons.date_range,
                color: const Color(0xFF0891B2),
              ),
            ],
          ),
          SectionTitle(context.tr('payments')),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              StatCard(
                width: w,
                title: context.tr('received_today'),
                value: pkr(store.paymentsToday),
                icon: Icons.payments_outlined,
                color: kGreen,
              ),
              StatCard(
                width: w,
                title: context.tr('received_month'),
                value: pkr(store.paymentsMonth),
                icon: Icons.calendar_month,
                color: kGreen,
              ),
              StatCard(
                width: w,
                title: context.tr('received_all'),
                value: pkr(store.paymentsAll),
                icon: Icons.account_balance_wallet_outlined,
                color: kGreen,
              ),
              StatCard(
                width: w,
                title: context.tr('outstanding'),
                value: pkr(store.outstanding),
                icon: Icons.request_quote_outlined,
                color: kRed,
              ),
            ],
          ),
          SectionTitle(context.tr('calendar')),
          SizedBox(
            height: 96,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 14,
              itemBuilder: (c, i) {
                final day = today.add(Duration(days: i));
                final n = store.dueOn(day).length;
                final isToday = i == 0;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _showDay(context, store, day),
                    child: Container(
                      width: 64,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isToday ? Theme.of(context).colorScheme.primaryContainer : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(weekdayText(day, lang), style: const TextStyle(fontSize: 12, color: kGrey)),
                          Text('${day.day}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          n == 0
                              ? const SizedBox(height: 18)
                              : Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SectionTitle(context.tr('due_soon')),
          if (soon.isEmpty) Text(context.tr('nothing_due')),
          for (final o in soon.take(6)) OrderTile(order: o),
        ],
      ),
    );
  }
}
