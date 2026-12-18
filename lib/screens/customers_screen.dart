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
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: results.length,
                    itemBuilder: (c, i) {
                      final cu = results[i];
                      final bal = store.customerBalance(cu.id);
                      return ListTile(
                        leading: CircleAvatar(child: Text(cu.name.substring(0, 1))),
                        title: Text(cu.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${cu.code}  ·  ${cu.phone}'),
                        trailing: Text(
                          balanceText(context, bal),
                          style: TextStyle(fontWeight: FontWeight.w700, color: balanceColor(bal)),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(builder: (_) => CustomerDetailScreen(customerId: cu.id)),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
