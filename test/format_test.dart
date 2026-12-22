import 'package:flutter_test/flutter_test.dart';
import 'package:tailorpro/core/format.dart';
import 'package:tailorpro/data/demo_store.dart';
import 'package:tailorpro/data/models.dart';

void main() {
  test('money formatting', () {
    expect(pkr(0), 'Rs 0');
    expect(pkr(1500), 'Rs 1,500');
    expect(pkr(1234567), 'Rs 1,234,567');
    expect(pkr(-300), '-Rs 300');
  });

  test('quarter inches', () {
    expect(inchText(42), '10½');
    expect(inchText(41), '10¼');
    expect(inchText(43), '10¾');
    expect(inchText(40), '10');
  });

  test('balance rules: cancel keeps payments as credit, refund is a negative payment', () {
    final s = DemoStore();
    final c = s.addCustomer(name: 'Test Customer');
    final item = OrderItem(person: c.primary, garmentKey: 'kameez', qty: 1, unitPrice: 2000);
    final o = s.addOrder(
      customer: c,
      category: OrderCategory.normal,
      dueDate: DateTime.now().add(const Duration(days: 7)),
      items: [item],
      urgentCharge: 500,
      discount: 300,
      advance: 800,
    );
    expect(s.customerBalance(c.id), 1200);
    s.cancelOrder(o, refund: false);
    expect(s.customerBalance(c.id), -800); // credit
    final o2 = s.addOrder(
      customer: c,
      category: OrderCategory.urgent,
      dueDate: DateTime.now().add(const Duration(days: 2)),
      items: [OrderItem(person: c.primary, garmentKey: 'shirt', qty: 1, unitPrice: 1000)],
      urgentCharge: 500,
      discount: 300,
    );
    expect(s.customerBalance(c.id), 700); // 1500 new order - 800 credit
    s.cancelOrder(o2, refund: true); // nothing paid on o2, so no refund payment
    expect(s.customerBalance(c.id), -800);
  });

  test('order total = items + urgent charge - extended discount', () {
    final s = DemoStore();
    final c = s.addCustomer(name: 'T');
    final a = s.addOrder(
      customer: c,
      category: OrderCategory.urgent,
      dueDate: DateTime.now(),
      items: [OrderItem(person: c.primary, garmentKey: 'kameez', qty: 2, unitPrice: 1000)],
      urgentCharge: 500,
      discount: 300,
    );
    expect(a.total, 2500);
    final b = s.addOrder(
      customer: c,
      category: OrderCategory.extended,
      dueDate: DateTime.now(),
      items: [OrderItem(person: c.primary, garmentKey: 'kameez', qty: 2, unitPrice: 1000)],
      urgentCharge: 500,
      discount: 300,
    );
    expect(b.total, 1700);
  });

  test('search finds Roman and Urdu spellings', () {
    final s = DemoStore();
    expect(s.search('usman').map((c) => c.name), contains('محمد عثمان'));
    expect(s.search('Ali').length, 2);
    expect(s.search('C-00003').single.name, 'Ahmed Butt');
  });
}
