import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/garments.dart';
import '../data/models.dart';
import '../state/app_state.dart';

const Map<String, int> _defaultPrice = {
  'kameez': 1800,
  'shalwar': 1000,
  'waskat': 4500,
  'pant': 2500,
  'shirt': 1800,
  'coat': 12000,
  'sherwani': 18000,
};

class OrderFormScreen extends StatefulWidget {
  final Customer? customer;
  const OrderFormScreen({super.key, this.customer});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  Customer? customer;
  OrderCategory category = OrderCategory.normal;
  late DateTime due;
  final List<OrderItem> items = <OrderItem>[];
  final _notes = TextEditingController();
  final _advance = TextEditingController();
  PayMethod advMethod = PayMethod.cash;

  @override
  void initState() {
    super.initState();
    customer = widget.customer;
    due = _defaultDue(OrderCategory.normal);
  }

  @override
  void dispose() {
    _notes.dispose();
    _advance.dispose();
    super.dispose();
  }

  DateTime _defaultDue(OrderCategory c) {
    final t = dateOnly(DateTime.now());
    switch (c) {
      case OrderCategory.urgent:
        return t.add(const Duration(days: 2));
      case OrderCategory.extended:
        return t.add(const Duration(days: 21));
      default:
        return t.add(const Duration(days: 7));
    }
  }

  int get _itemsTotal => items.fold<int>(0, (s, i) => s + i.lineTotal);

  Future<void> _addItem() async {
    final c = customer;
    if (c == null) {
      snack(context, context.trNow('select_customer_first'));
      return;
    }
    final it = await showModalBottomSheet<OrderItem>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ItemSheet(customer: c),
    );
    if (it != null) setState(() => items.add(it));
  }

  void _save() {
    final app = context.read<AppState>();
    final store = context.read<DemoStore>();
    final c = customer;
    if (c == null) {
      snack(context, app.tr('select_customer_first'));
      return;
    }
    if (items.isEmpty) {
      snack(context, app.tr('add_one_item'));
      return;
    }
    final adv = int.tryParse(_advance.text.trim()) ?? 0;
    final o = store.addOrder(
      customer: c,
      category: category,
      dueDate: due,
      items: List<OrderItem>.from(items),
      urgentCharge: app.urgentCharge,
      discount: app.extendedDiscount,
      notes: _notes.text.trim(),
      advance: adv,
      advanceMethod: advMethod,
    );
    snack(context, '${app.tr('saved')}: ${o.no}');
    Navigator.pop(context, o);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lang = app.lang;
    final urgent = category == OrderCategory.urgent ? app.urgentCharge : 0;
    final disc = category == OrderCategory.extended ? app.extendedDiscount : 0;
    final total = _itemsTotal + urgent - disc;
    final today = dateOnly(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('new_order'))),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: Text('${context.tr('save_order')}  ·  ${pkr(total)}'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(customer?.name ?? context.tr('select_customer')),
              subtitle: customer == null ? null : Text('${customer!.code}  ·  ${customer!.phone}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final c = await pickCustomer(context);
                if (c != null) {
                  setState(() {
                    customer = c;
                    items.clear();
                  });
                }
              },
            ),
          ),
          SectionTitle(context.tr('category')),
          SegmentedButton<OrderCategory>(
            segments: [
              ButtonSegment<OrderCategory>(value: OrderCategory.normal, label: Text(context.tr('normal'))),
              ButtonSegment<OrderCategory>(value: OrderCategory.urgent, label: Text(context.tr('urgent'))),
              ButtonSegment<OrderCategory>(value: OrderCategory.extended, label: Text(context.tr('extended'))),
            ],
            selected: {category},
            onSelectionChanged: (s) => setState(() {
              category = s.first;
              due = _defaultDue(category);
            }),
          ),
          const SizedBox(height: 6),
          Text(
            category == OrderCategory.urgent
                ? '${context.tr('urgent_charge')}: +${pkr(app.urgentCharge)}'
                : category == OrderCategory.extended
                    ? '${context.tr('extended_discount')}: -${pkr(app.extendedDiscount)}'
                    : context.tr('normal_hint'),
            style: const TextStyle(color: kGrey),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.event),
              title: Text(context.tr('due_date')),
              subtitle: Text(dateText(due, lang)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: due.isBefore(today) ? today : due,
                  firstDate: today,
                  lastDate: today.add(const Duration(days: 400)),
                );
                if (d != null) setState(() => due = dateOnly(d));
              },
            ),
          ),
          SectionTitle(
            context.tr('items'),
            trailing: FilledButton.tonalIcon(
              onPressed: _addItem,
              icon: const Icon(Icons.add),
              label: Text(context.tr('add_item')),
            ),
          ),
          if (items.isEmpty) Text(context.tr('no_items_yet'), style: const TextStyle(color: kGrey)),
          for (int i = 0; i < items.length; i++)
            Card(
              child: ListTile(
                title: Text(
                  '${lang == 'ur' ? garmentByKey(items[i].garmentKey).ur : garmentByKey(items[i].garmentKey).ru}  ×${items[i].qty}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(items[i].values.isEmpty
                    ? '${items[i].person.name}  ·  ⚠ ${context.tr('no_previous_measurement')}'
                    : '${items[i].person.name}  ·  ${context.tr('measurement_loaded')}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(pkr(items[i].lineTotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => items.removeAt(i)),
                    ),
                  ],
                ),
              ),
            ),
          SectionTitle(context.tr('totals')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  InfoRow(context.tr('items_total'), pkr(_itemsTotal)),
                  if (urgent > 0) InfoRow(context.tr('urgent_charge'), '+ ${pkr(urgent)}'),
                  if (disc > 0) InfoRow(context.tr('extended_discount'), '- ${pkr(disc)}'),
                  InfoRow(context.tr('total'), pkr(total)),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('advance_payment')),
          TextField(
            controller: _advance,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: dec(context.tr('amount'), prefix: 'Rs '),
          ),
          const SizedBox(height: 10),
          SegmentedButton<PayMethod>(
            segments: [
              for (final m in PayMethod.values)
                ButtonSegment<PayMethod>(value: m, label: Text(context.tr(methodKey(m)))),
            ],
            selected: {advMethod},
            onSelectionChanged: (s) => setState(() => advMethod = s.first),
          ),
          const SizedBox(height: 14),
          TextField(controller: _notes, maxLines: 2, decoration: dec(context.tr('notes'))),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Bottom sheet that builds one order item and copies the latest measurement as an immutable snapshot.
class _ItemSheet extends StatefulWidget {
  final Customer customer;
  const _ItemSheet({required this.customer});

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late Person person;
  String garmentKey = 'kameez';
  int qty = 1;
  String cloth = 'tailor';
  bool priceTouched = false;
  final _price = TextEditingController(text: '${_defaultPrice['kameez']}');
  final _instr = TextEditingController();

  @override
  void initState() {
    super.initState();
    person = widget.customer.persons.first;
  }

  @override
  void dispose() {
    _price.dispose();
    _instr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final lang = context.lang;
    final m = store.latestMeasurement(person.id, garmentKey);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('add_item'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(context.tr('person'), style: const TextStyle(fontWeight: FontWeight.w600)),
            Wrap(
              spacing: 8,
              children: [
                for (final p in widget.customer.persons)
                  ChoiceChip(
                    label: Text(p.name),
                    selected: person.id == p.id,
                    onSelected: (_) => setState(() => person = p),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(context.tr('garment'), style: const TextStyle(fontWeight: FontWeight.w600)),
            Wrap(
              spacing: 8,
              children: [
                for (final g in kGarments)
                  ChoiceChip(
                    label: Text(lang == 'ur' ? g.ur : g.ru),
                    selected: garmentKey == g.key,
                    onSelected: (_) => setState(() {
                      garmentKey = g.key;
                      if (!priceTouched) _price.text = '${_defaultPrice[g.key] ?? 0}';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: m == null ? const Color(0xFFFBF0DA) : const Color(0xFFE3F3EA),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(m == null ? Icons.warning_amber : Icons.check_circle_outline,
                      color: m == null ? const Color(0xFFB7791F) : kGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(m == null
                        ? context.tr('no_previous_measurement')
                        : '${context.tr('latest_will_be_copied')} v${m.version} (${dateText(m.date, lang)})'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(context.tr('qty'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: qty > 1 ? () => setState(() => qty--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('$qty', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                IconButton.filledTonal(
                  onPressed: qty < 20 ? () => setState(() => qty++) : null,
                  icon: const Icon(Icons.add),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: dec(context.tr('price_each'), prefix: 'Rs '),
                    onChanged: (_) => priceTouched = true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment<String>(value: 'tailor', label: Text(context.tr('cloth_tailor'))),
                ButtonSegment<String>(value: 'customer', label: Text(context.tr('cloth_customer'))),
              ],
              selected: {cloth},
              onSelectionChanged: (s) => setState(() => cloth = s.first),
            ),
            const SizedBox(height: 12),
            TextField(controller: _instr, decoration: dec(context.tr('instructions'))),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                final it = OrderItem(
                  person: person,
                  garmentKey: garmentKey,
                  qty: qty,
                  unitPrice: int.tryParse(_price.text.trim()) ?? 0,
                  values: m == null ? <String, int>{} : Map<String, int>.from(m.values),
                  styles: m == null ? <String, String>{} : Map<String, String>.from(m.styles),
                  fit: m?.fit ?? 'normal',
                  cloth: cloth,
                  instructions: _instr.text.trim(),
                );
                Navigator.pop(context, it);
              },
              icon: const Icon(Icons.check),
              label: Text(context.tr('add_item')),
            ),
          ],
        ),
      ),
    );
  }
}
