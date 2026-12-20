import 'package:flutter/foundation.dart';

import '../core/roman_normalizer.dart';
import 'garments.dart';
import 'models.dart';

/// In-memory demo data store (Day 4). Replaced by the encrypted SQLite repositories on Day 6-10.
/// All balance rules follow design/schema.sql (balances are derived, refunds are negative payments).
class DemoStore extends ChangeNotifier {
  final List<Customer> customers = <Customer>[];
  final List<Order> orders = <Order>[];
  final List<Payment> payments = <Payment>[];
  final List<MeasurementRecord> measurements = <MeasurementRecord>[];

  int _cid = 1;
  int _pid = 1;
  int _oid = 1;
  int _payId = 1;

  DemoStore() {
    _seed();
  }

  DateTime get today => dateOnly(DateTime.now());

  List<Customer> get active => customers.where((c) => !c.deleted).toList();

  Customer? customerById(int id) {
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Customer? customerByCode(String code) {
    final up = code.toUpperCase();
    for (final c in customers) {
      if (c.code.toUpperCase() == up) return c;
    }
    return null;
  }

  Order? orderById(int id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  // ---------------- search (same rules as design: name key, skeleton fallback, phone, code) ----------------
  List<Customer> search(String query) {
    final q = query.trim();
    final list = active;
    if (q.isEmpty) {
      list.sort((a, b) => nameKey(a.name).compareTo(nameKey(b.name)));
      return list;
    }
    final upper = q.toUpperCase();
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    final phoneQuery = q.replaceAll(RegExp(r'[0-9 +\-]'), '').isEmpty;
    final k = nameKey(q);
    final sk = nameSkel(q);
    final res = <Customer>[];
    for (final c in list) {
      bool hit = false;
      if (upper.startsWith('C-')) {
        hit = c.code.toUpperCase().startsWith(upper);
      } else if (phoneQuery && digits.length >= 3) {
        hit = c.phone.replaceAll(RegExp(r'[^0-9]'), '').contains(digits);
      } else if (k.isNotEmpty) {
        final ck = nameKey(c.name);
        if (ck.startsWith(k) || ck.contains(' $k')) {
          hit = true;
        } else if (sk.replaceAll(' ', '').length >= 3) {
          final cs = nameSkel(c.name);
          hit = cs.startsWith(sk) || cs.contains(' $sk');
        }
      }
      if (hit) res.add(c);
    }
    res.sort((a, b) => nameKey(a.name).compareTo(nameKey(b.name)));
    return res;
  }

  // ---------------- derived money ----------------
  int customerBalance(int cid) {
    int t = 0;
    for (final o in orders) {
      if (o.customerId == cid && o.status != OrderStatus.cancelled) t += o.total;
    }
    int p = 0;
    for (final x in payments) {
      if (x.customerId == cid) p += x.amount;
    }
    return t - p;
  }

  int orderPaid(int oid) {
    int p = 0;
    for (final x in payments) {
      if (x.orderId == oid) p += x.amount;
    }
    return p;
  }

  int orderBalance(Order o) => o.total - orderPaid(o.id);

  bool isOpen(Order o) => o.status == OrderStatus.pending || o.status == OrderStatus.inProgress;

  bool isOverdue(Order o) => isOpen(o) && o.dueDate.isBefore(today);

  List<Order> ordersOf(int cid) {
    final r = orders.where((o) => o.customerId == cid).toList();
    r.sort((a, b) => b.orderDate.compareTo(a.orderDate));
    return r;
  }

  List<Payment> paymentsOf(int cid) {
    final r = payments.where((p) => p.customerId == cid).toList();
    r.sort((a, b) => b.paidAt.compareTo(a.paidAt));
    return r;
  }

  List<Payment> paymentsOfOrder(int oid) {
    final r = payments.where((p) => p.orderId == oid).toList();
    r.sort((a, b) => b.paidAt.compareTo(a.paidAt));
    return r;
  }

  // ---------------- dashboard figures ----------------
  int get totalCustomers => active.length;

  int countStatus(OrderStatus s) => orders.where((o) => o.status == s).length;

  int get urgentOpen => orders
      .where((o) =>
          o.category == OrderCategory.urgent &&
          (o.status == OrderStatus.pending ||
              o.status == OrderStatus.inProgress ||
              o.status == OrderStatus.ready))
      .length;

  List<Order> dueOn(DateTime day) {
    final d = dateOnly(day);
    return orders.where((o) => isOpen(o) && dateOnly(o.dueDate) == d).toList();
  }

  int get dueTodayCount => dueOn(today).length;

  int get dueNext7Count {
    int n = 0;
    for (int i = 1; i <= 7; i++) {
      n += dueOn(today.add(Duration(days: i))).length;
    }
    return n;
  }

  List<Order> get overdueOrders {
    final r = orders.where(isOverdue).toList();
    r.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return r;
  }

  int get overdueCount => overdueOrders.length;

  int get paymentsToday {
    int s = 0;
    for (final p in payments) {
      if (dateOnly(p.paidAt) == today) s += p.amount;
    }
    return s;
  }

  int get paymentsMonth {
    final from = DateTime(today.year, today.month, 1);
    int s = 0;
    for (final p in payments) {
      if (!p.paidAt.isBefore(from)) s += p.amount;
    }
    return s;
  }

  int get paymentsAll => payments.fold<int>(0, (s, p) => s + p.amount);

  int get outstanding {
    int t = 0;
    for (final o in orders) {
      if (o.status != OrderStatus.cancelled) t += o.total;
    }
    return t - paymentsAll;
  }

  // ---------------- measurements ----------------
  MeasurementRecord? latestMeasurement(int personId, String garmentKey) {
    MeasurementRecord? best;
    for (final m in measurements) {
      if (m.personId == personId && m.garmentKey == garmentKey) {
        if (best == null || m.version > best.version) best = m;
      }
    }
    return best;
  }

  List<MeasurementRecord> history(int personId, String garmentKey) {
    final r = measurements
        .where((m) => m.personId == personId && m.garmentKey == garmentKey)
        .toList();
    r.sort((a, b) => b.version.compareTo(a.version));
    return r;
  }

  MeasurementRecord addMeasurement({
    required Person person,
    required String garmentKey,
    required Map<String, int> values,
    required Map<String, String> styles,
    required String fit,
  }) {
    final prev = latestMeasurement(person.id, garmentKey);
    final rec = MeasurementRecord(
      personId: person.id,
      garmentKey: garmentKey,
      version: (prev?.version ?? 0) + 1,
      date: DateTime.now(),
      values: Map<String, int>.from(values),
      styles: Map<String, String>.from(styles),
      fit: fit,
    );
    measurements.add(rec);
    notifyListeners();
    return rec;
  }

  // ---------------- customers ----------------
  Customer addCustomer({
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
  }) {
    final id = _cid++;
    final c = Customer(
      id: id,
      code: 'C-${id.toString().padLeft(5, '0')}',
      name: name,
      phone: phone,
      address: address,
      notes: notes,
    );
    c.persons.add(Person(id: _pid++, name: name, relation: 'self'));
    customers.add(c);
    notifyListeners();
    return c;
  }

  Person addPerson(Customer c, String name, String relation) {
    final p = Person(id: _pid++, name: name, relation: relation);
    c.persons.add(p);
    notifyListeners();
    return p;
  }

  void deleteCustomer(Customer c) {
    c.deleted = true; // recycle bin (restore screen comes on Day 7)
    notifyListeners();
  }

  // ---------------- orders ----------------
  Order addOrder({
    required Customer customer,
    required OrderCategory category,
    required DateTime dueDate,
    required List<OrderItem> items,
    required int urgentCharge,
    required int discount,
    String notes = '',
    int advance = 0,
    PayMethod advanceMethod = PayMethod.cash,
  }) {
    final id = _oid++;
    final o = Order(
      id: id,
      no: 'O-${id.toString().padLeft(6, '0')}',
      customerId: customer.id,
      category: category,
      status: OrderStatus.pending,
      orderDate: today,
      dueDate: dateOnly(dueDate),
      items: items,
      urgentCharge: category == OrderCategory.urgent ? urgentCharge : 0,
      discount: category == OrderCategory.extended ? discount : 0,
      notes: notes,
    );
    orders.add(o);
    if (advance > 0) {
      addPayment(customer: customer, order: o, amount: advance, method: advanceMethod, notify: false);
    }
    notifyListeners();
    return o;
  }

  void setStatus(Order o, OrderStatus s) {
    o.status = s;
    notifyListeners();
  }

  /// Cancel keeps all payments. refund=true records a refund (negative payment) for what was paid on this order;
  /// refund=false keeps the money as customer credit (balance simply goes negative).
  void cancelOrder(Order o, {required bool refund}) {
    final paid = orderPaid(o.id);
    o.status = OrderStatus.cancelled;
    o.cancelNote = refund ? 'refund' : 'credit';
    final c = customerById(o.customerId);
    if (refund && paid > 0 && c != null) {
      addPayment(customer: c, order: o, amount: -paid, method: PayMethod.cash, notify: false);
    }
    notifyListeners();
  }

  Payment addPayment({
    required Customer customer,
    Order? order,
    required int amount,
    required PayMethod method,
    String txnRef = '',
    DateTime? at,
    bool notify = true,
  }) {
    final id = _payId++;
    final p = Payment(
      id: id,
      receiptNo: 'R-${id.toString().padLeft(6, '0')}',
      customerId: customer.id,
      orderId: order?.id,
      amount: amount,
      method: method,
      txnRef: txnRef,
      paidAt: at ?? DateTime.now(),
    );
    payments.add(p);
    if (notify) notifyListeners();
    return p;
  }

  // ---------------- demo data ----------------
  void _seed() {
    final t = today;

    final ali = addCustomer(name: 'Ali Khan', phone: '0300 1234567', address: 'Chak 12, Sahiwal', notes: 'Regular customer');
    final bilal = addPerson(ali, 'Bilal (son)', 'son');
    final ali2 = addCustomer(name: 'Ali Raza', phone: '0321 7654321', address: 'Main Bazaar');
    final ahmed = addCustomer(name: 'Ahmed Butt', phone: '0333 5550101', address: 'Model Town');
    final usman = addCustomer(name: 'محمد عثمان', phone: '0345 2223344', address: 'Gulshan Colony');
    final hassan = addCustomer(name: 'Hassan Malik', phone: '0312 9988776', address: 'Railway Road');
    final imran = addCustomer(name: 'Imran Sheikh', phone: '0301 4445566', address: 'Chak 7');
    final faisal = addCustomer(name: 'Faisal Mirza', phone: '0322 1112233', address: 'Bank Road');
    final waqas = addCustomer(name: 'وقاص احمد', phone: '0334 7778899', address: 'Satellite Town');

    // measurements (quarter-inches: 44 in = 176)
    measurements.add(MeasurementRecord(
      personId: ali.primary.id, garmentKey: 'kameez', version: 1,
      date: t.subtract(const Duration(days: 200)),
      values: {'lambai': 172, 'teera': 70, 'bazu': 94, 'chhati': 156, 'kamar': 148, 'daman': 92, 'gala': 62, 'kaff': 35, 'bazu_moti': 54, 'kulha': 164},
      styles: {'gala_style': 'band', 'jaib': 'side'}, fit: 'normal'));
    measurements.add(MeasurementRecord(
      personId: ali.primary.id, garmentKey: 'kameez', version: 2,
      date: t.subtract(const Duration(days: 45)),
      values: {'lambai': 174, 'teera': 71, 'bazu': 95, 'chhati': 160, 'kamar': 152, 'daman': 94, 'gala': 63, 'kaff': 36, 'bazu_moti': 55, 'kulha': 166},
      styles: {'gala_style': 'band', 'jaib': 'side', 'chaak': 'normal'}, fit: 'normal'));
    measurements.add(MeasurementRecord(
      personId: ali.primary.id, garmentKey: 'shalwar', version: 1,
      date: t.subtract(const Duration(days: 45)),
      values: {'lambai': 160, 'pancha': 36, 'kamar': 152, 'gher': 120, 'ran': 96, 'kulha': 166},
      styles: {'type': 'shalwar', 'waist': 'nala'}, fit: 'dheela'));
    measurements.add(MeasurementRecord(
      personId: bilal.id, garmentKey: 'kameez', version: 1,
      date: t.subtract(const Duration(days: 20)),
      values: {'lambai': 130, 'teera': 56, 'bazu': 74, 'chhati': 116, 'kamar': 108, 'daman': 76, 'gala': 52, 'kaff': 28},
      styles: {'gala_style': 'collar'}, fit: 'normal'));
    measurements.add(MeasurementRecord(
      personId: ahmed.primary.id, garmentKey: 'pant', version: 1,
      date: t.subtract(const Duration(days: 60)),
      values: {'lambai': 156, 'kamar': 140, 'kulha': 168, 'ran': 100, 'gutna': 76, 'mori': 66, 'rise': 44},
      styles: {'pleats': 'none', 'pockets': 'slant'}, fit: 'tang'));
    measurements.add(MeasurementRecord(
      personId: ahmed.primary.id, garmentKey: 'shirt', version: 1,
      date: t.subtract(const Duration(days: 60)),
      values: {'lambai': 120, 'teera': 72, 'bazu': 96, 'chhati': 164, 'kamar': 150, 'collar_size': 64, 'kaff': 36},
      styles: {'collar_type': 'regular'}, fit: 'normal'));

    OrderItem item(Person p, String g, int qty, int price) {
      final m = latestMeasurement(p.id, g);
      return OrderItem(
        person: p,
        garmentKey: g,
        qty: qty,
        unitPrice: price,
        values: m == null ? <String, int>{} : Map<String, int>.from(m.values),
        styles: m == null ? <String, String>{} : Map<String, String>.from(m.styles),
        fit: m?.fit ?? 'normal',
      );
    }

    Order mk(Customer c, OrderCategory cat, OrderStatus st, int dueOffset, int orderAgo, List<OrderItem> items) {
      final id = _oid++;
      final o = Order(
        id: id,
        no: 'O-${id.toString().padLeft(6, '0')}',
        customerId: c.id,
        category: cat,
        status: st,
        orderDate: t.subtract(Duration(days: orderAgo)),
        dueDate: t.add(Duration(days: dueOffset)),
        items: items,
        urgentCharge: cat == OrderCategory.urgent ? 500 : 0,
        discount: cat == OrderCategory.extended ? 300 : 0,
      );
      orders.add(o);
      return o;
    }

    void pay(Customer c, Order? o, int amt, PayMethod m, int daysAgo, {String ref = ''}) {
      addPayment(
        customer: c,
        order: o,
        amount: amt,
        method: m,
        txnRef: ref,
        at: DateTime.now().subtract(Duration(days: daysAgo)),
        notify: false,
      );
    }

    final o1 = mk(ali, OrderCategory.normal, OrderStatus.pending, 1, 5,
        [item(ali.primary, 'kameez', 2, 1800), item(ali.primary, 'shalwar', 2, 1000)]);
    pay(ali, o1, 2000, PayMethod.cash, 5);
    final o2 = mk(ali, OrderCategory.normal, OrderStatus.inProgress, 4, 2, [item(bilal, 'kameez', 1, 1800)]);
    pay(ali, o2, 500, PayMethod.cash, 0);
    final o3 = mk(ali, OrderCategory.normal, OrderStatus.collected, -30, 40, [item(ali.primary, 'waskat', 1, 4500)]);
    pay(ali, o3, 4500, PayMethod.cash, 32);

    final o4 = mk(ahmed, OrderCategory.urgent, OrderStatus.pending, 0, 2,
        [item(ahmed.primary, 'pant', 1, 2500), item(ahmed.primary, 'shirt', 1, 1800)]);
    pay(ahmed, o4, 1000, PayMethod.easypaisa, 2, ref: 'EP-883201');
    final o5 = mk(ahmed, OrderCategory.normal, OrderStatus.ready, -1, 9, [item(ahmed.primary, 'kameez', 2, 2000)]);
    pay(ahmed, o5, 1000, PayMethod.cash, 9);

    final o6 = mk(usman, OrderCategory.extended, OrderStatus.pending, 20, 3, [item(usman.primary, 'sherwani', 1, 18000)]);
    pay(usman, o6, 5000, PayMethod.jazzcash, 3, ref: 'JC-120044');

    mk(hassan, OrderCategory.normal, OrderStatus.pending, -3, 10, [item(hassan.primary, 'kameez', 1, 2000)]);

    final o8 = mk(imran, OrderCategory.normal, OrderStatus.inProgress, 6, 1, [item(imran.primary, 'kameez', 3, 1800)]);
    pay(imran, o8, 2000, PayMethod.cash, 0);

    final o9 = mk(faisal, OrderCategory.normal, OrderStatus.cancelled, 5, 12, [item(faisal.primary, 'coat', 1, 12000)]);
    o9.cancelNote = 'credit';
    pay(faisal, o9, 3000, PayMethod.cash, 12);

    final o10 = mk(waqas, OrderCategory.normal, OrderStatus.collected, -10, 20, [item(waqas.primary, 'kameez', 2, 1900)]);
    pay(waqas, o10, 3300, PayMethod.cash, 11);

    mk(ali2, OrderCategory.normal, OrderStatus.pending, 2, 1, [item(ali2.primary, 'shirt', 2, 1500)]);
  }
}
