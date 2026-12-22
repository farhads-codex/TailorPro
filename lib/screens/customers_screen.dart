import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../state/app_state.dart';
import 'customer_detail_screen.dart';
import 'customer_form_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final results = store.search(q);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('customers'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CustomerFormScreen()));
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(context.tr('add_customer')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: dec(context.tr('search_hint')).copyWith(prefixIcon: const Icon(Icons.search)),
              onChanged: (v) => setState(() => q = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('${results.length} ${context.tr('customers')}', style: const TextStyle(color: kGrey)),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(child: Text(context.tr('no_results')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: results.length,
                    itemBuilder: (c, i) {
                      final cu = results[i];
                      final bal = store.customerBalance(cu.id);
                      return PremiumCard(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(builder: (_) => CustomerDetailScreen(customerId: cu.id)),
                          );
                        },
                        child: Row(
                          children: [
                            Avatar(name: cu.name, size: 48),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cu.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${cu.code}  \u00b7  ${cu.phone}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: kGrey, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            BalanceBadge(bal),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
