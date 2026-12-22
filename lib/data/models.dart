// Data models (Day 4: in-memory demo; the same shapes map to schema.sql on Day 6-10).

enum OrderStatus { pending, inProgress, ready, collected, cancelled }

enum OrderCategory { normal, urgent, extended }

enum PayMethod { cash, easypaisa, jazzcash }

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class Person {
  final int id;
  String name;
  String relation;
  Person({required this.id, required this.name, required this.relation});
}

class Customer {
  final int id;
  final String code;
  String name;
  String phone;
  String address;
  String notes;
  bool deleted;
  final List<Person> persons;

  Customer({
    required this.id,
    required this.code,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    this.deleted = false,
    List<Person>? persons,
  }) : persons = persons ?? <Person>[];

  Person get primary => persons.first;
}

class MeasurementRecord {
  final int personId;
  final String garmentKey;
  final int version;
  final DateTime date;
  final Map<String, int> values; // quarter-inches
  final Map<String, String> styles;
  final String fit; // tang | normal | dheela

  MeasurementRecord({
    required this.personId,
    required this.garmentKey,
    required this.version,
    required this.date,
    required this.values,
    required this.styles,
    required this.fit,
  });
}

class OrderItem {
  final Person person;
  final String garmentKey;
  int qty;
  int unitPrice;
  // immutable snapshot of the measurements at the time of ordering
  final Map<String, int> values;
  final Map<String, String> styles;
  final String fit;
  final String cloth; // tailor | customer
  final String instructions;

  OrderItem({
    required this.person,
    required this.garmentKey,
    this.qty = 1,
    this.unitPrice = 0,
    Map<String, int>? values,
    Map<String, String>? styles,
    this.fit = 'normal',
    this.cloth = 'tailor',
    this.instructions = '',
  })  : values = values ?? <String, int>{},
        styles = styles ?? <String, String>{};

  int get lineTotal => qty * unitPrice;
}

class Order {
  final int id;
  final String no;
  final int customerId;
  OrderCategory category;
  OrderStatus status;
  final DateTime orderDate;
  DateTime dueDate;
  final List<OrderItem> items;
  int urgentCharge;
  int discount;
  String notes;
  String cancelNote; // '' | refund | credit

  Order({
    required this.id,
    required this.no,
    required this.customerId,
    required this.category,
    required this.status,
    required this.orderDate,
    required this.dueDate,
    required this.items,
    this.urgentCharge = 0,
    this.discount = 0,
    this.notes = '',
    this.cancelNote = '',
  });

  int get itemsTotal => items.fold<int>(0, (s, i) => s + i.lineTotal);
  int get total => itemsTotal + urgentCharge - discount;
}

class Payment {
  final int id;
  final String receiptNo;
  final int customerId;
  final int? orderId;
  final int amount; // negative = refund
  final PayMethod method;
  final String txnRef;
  final DateTime paidAt;

  Payment({
    required this.id,
    required this.receiptNo,
    required this.customerId,
    required this.orderId,
    required this.amount,
    required this.method,
    required this.txnRef,
    required this.paidAt,
  });
}
