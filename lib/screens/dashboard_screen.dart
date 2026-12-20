import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/design.dart';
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
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dateText(day, ctx.lang), style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final o in list) OrderTile(order: o),
            ],
          ),
        ),
      ),
    );
  }

  String _greeting(BuildContext context) {
    final h = DateTime.now().hour;
    if (h < 12) return context.tr('greet_morning');
    if (h < 17) return context.tr('greet_afternoon');
    return context.tr('greet_evening');
  }

  Widget _glass(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withAlpha(34)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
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
    final topPad = MediaQuery.of(context).padding.top;

    final soon = store.orders
        .where((o) => store.isOpen(o) && !o.dueDate.isAfter(today.add(const Duration(days: 7))))
        .toList();
    soon.sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          HeroHeader(
            padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting(context), style: const TextStyle(color: AppColors.goldLight, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text(
                            context.tr('app_name'),
                            style: const TextStyle(
                              fontFamily: 'CrimsonPro',
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: Colors.white.withAlpha(24),
                      shape: CircleBorder(side: BorderSide(color: Colors.white.withAlpha(34))),
                      child: IconButton(
                        icon: const Icon(Icons.lock_outline, color: Colors.white),
                        tooltip: context.tr('lock_now'),
                        onPressed: () => context.read<AppState>().lock(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(context.tr('to_collect'), style: const TextStyle(color: AppColors.goldLight, fontSize: 13.5)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    pkr(store.outstanding),
                    style: const TextStyle(
                      fontFamily: 'CrimsonPro',
                      fontSize: 44,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _glass(context.tr('received_today'), pkr(store.paymentsToday)),
                    const SizedBox(width: 10),
                    _glass(context.tr('received_month'), pkr(store.paymentsMonth)),
                    const SizedBox(width: 10),
                    _glass(context.tr('received_all'), pkr(store.paymentsAll)),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(context.tr('overview')),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    StatCard(
                      width: w,
                      title: context.tr('total_customers'),
                      value: '${store.totalCustomers}',
                      icon: Icons.people_alt_outlined,
                      color: AppColors.emerald700,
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
                      color: AppColors.goldDeep,
                    ),
                    StatCard(
                      width: w,
                      title: context.tr('overdue'),
                      value: '${store.overdueCount}',
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.danger,
                    ),
                    StatCard(
                      width: w,
                      title: context.tr('due_today'),
                      value: '${store.dueTodayCount}',
                      icon: Icons.today,
                      color: AppColors.emerald500,
                    ),
                    StatCard(
                      width: w,
                      title: context.tr('due_next7'),
                      value: '${store.dueNext7Count}',
                      icon: Icons.date_range,
                      color: AppColors.info,
                    ),
                  ],
                ),
                SectionTitle(context.tr('calendar')),
                SizedBox(
                  height: 106,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: 14,
                    itemBuilder: (c, i) {
                      final day = today.add(Duration(days: i));
                      final n = store.dueOn(day).length;
                      final isToday = i == 0;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10, top: 2, bottom: 6),
                        child: GestureDetector(
                          onTap: () => _showDay(context, store, day),
                          child: Container(
                            width: 62,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: isToday ? AppGradients.emerald : null,
                              color: isToday ? null : AppColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: isToday ? null : Border.all(color: AppColors.line),
                              boxShadow: isToday ? AppShadows.lifted : AppShadows.soft,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  weekdayText(day, lang),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: isToday ? Colors.white70 : AppColors.inkSoft,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    color: isToday ? Colors.white : AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                n == 0
                                    ? const SizedBox(height: 18)
                                    : Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          gradient: AppGradients.gold,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '$n',
                                          style: const TextStyle(
                                            color: AppColors.emerald950,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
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
                if (soon.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(context.tr('nothing_due'), style: const TextStyle(color: AppColors.inkSoft)),
                  ),
                for (final o in soon.take(6)) OrderTile(order: o),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
