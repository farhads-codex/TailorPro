import '../core/format.dart';
import '../core/roman_normalizer.dart';
import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../data/garments.dart';
import '../data/models.dart';

// DEMO ONLY (Day 4): a tiny keyword matcher that shows how the assistant screen will behave.
// The real pipeline (speech-to-text -> trained NLU model -> entity resolution -> predefined functions)
// replaces this on Days 12, 15 and 16. Answers always come from the store, never generated text.

class ChipAction {
  final String label;
  final String send;
  const ChipAction(this.label, this.send);
}

class PaymentDraft {
  final Customer customer;
  int amount;
  PayMethod method;
  final Order? order;
  String state; // pending | confirmed | cancelled
  PaymentDraft({
    required this.customer,
    required this.amount,
    required this.method,
    required this.order,
    this.state = 'pending',
  });
}

class ChatMsg {
  final bool fromUser;
  final String text;
  final String title;
  final List<String> lines;
  final List<ChipAction> chips;
  final PaymentDraft? draft;
  final Customer? openOrderFor;

  ChatMsg({
    required this.fromUser,
    this.text = '',
    this.title = '',
    this.lines = const <String>[],
    this.chips = const <ChipAction>[],
    this.draft,
    this.openOrderFor,
  });
}

class DemoAssistant {
  static const Map<String, int> _numWords = {
    'ek hazar': 1000,
    'do hazar': 2000,
    'teen hazar': 3000,
    'char hazar': 4000,
    'paanch hazar': 5000,
    'dhai hazar': 2500,
    'paanch sau': 500,
    'do sau': 200,
    'teen sau': 300,
    'ایک ہزار': 1000,
    'دو ہزار': 2000,
    'تین ہزار': 3000,
    'پانچ ہزار': 5000,
    'ڈھائی ہزار': 2500,
    'پانچ سو': 500,
  };

  static const Set<String> _stop = {
    'kitna', 'kitne', 'paisa', 'paise', 'baqi', 'baki', 'order', 'orders', 'naya', 'bana', 'banao',
    'ready', 'dikhao', 'rupay', 'cash', 'diye', 'hain', 'payment', 'record', 'show',
    'balance', 'owe', 'much', 'does', 'paid', 'rupees', 'details', 'detail', 'latest', 'last',
    'measurements', 'measurement', 'purani', 'naap', 'size', 'sizes', 'aaj', 'today', 'tomorrow',
  };

  static bool _has(String q, List<String> words) {
    for (final w in words) {
      final ascii = RegExp(r'^[a-z0-9 ]+$').hasMatch(w);
      if (ascii) {
        if (RegExp('(^|[^a-z])' + RegExp.escape(w) + r'([^a-z]|$)').hasMatch(q)) return true;
      } else if (q.contains(w)) {
        return true;
      }
    }
    return false;
  }

  static List<Customer> _findCustomers(String q, DemoStore store) {
    final code = RegExp(r'c-\d{5}').firstMatch(q);
    if (code != null) {
      final c = store.customerByCode(code.group(0)!);
      return c == null ? <Customer>[] : <Customer>[c];
    }
    final tokens = q.split(RegExp(r'[\s,.?!؟،]+')).where((t) => t.length >= 2).toList();
    final found = <Customer>[];
    for (final c in store.active) {
      final words = nameKey(c.name).split(' ');
      for (final t in tokens) {
        final k = nameKey(t);
        if (k.length < 3 || _stop.contains(t)) continue;
        if (words.contains(k) || (k.length >= 4 && words.any((w) => w.startsWith(k)))) {
          found.add(c);
          break;
        }
      }
    }
    return found;
  }

  static int? _amount(String q) {
    for (final e in _numWords.entries) {
      if (q.contains(e.key)) return e.value;
    }
    final m = RegExp(r'(\d[\d,]{1,8})').firstMatch(q);
    if (m == null) return null;
    return int.tryParse(m.group(1)!.replaceAll(',', ''));
  }

  static List<ChatMsg> reply(String raw, DemoStore store, String Function(String) tr) {
    final q = raw.toLowerCase().trim();
    final today = store.today;

    ChatMsg card(String title, List<String> lines, {List<ChipAction> chips = const <ChipAction>[], Customer? open}) {
      return ChatMsg(fromUser: false, title: title, lines: lines, chips: chips, openOrderFor: open);
    }

    // ---- intents that need no customer ----
    final paySummary = _has(q, [
      'payment aayi', 'kitna paisa mila', 'kitne paise aaye', 'received today', 'wasooli', 'collection',
      'how much did i receive', 'کتنے پیسے آئے', 'کتنی وصولی', 'کتنی ادائیگی',
    ]);
    if (paySummary) {
      return [
        card(tr('ai_payments_title'), [
          '${tr('received_today')}: ${pkr(store.paymentsToday)}',
          '${tr('received_month')}: ${pkr(store.paymentsMonth)}',
          '${tr('received_all')}: ${pkr(store.paymentsAll)}',
        ]),
      ];
    }

    if (_has(q, ['late', 'overdue', 'delayed', 'der se', 'لیٹ', 'تاریخ گزر'])) {
      final list = store.overdueOrders;
      return [
        card(tr('ai_overdue_title'), list.isEmpty
            ? [tr('nothing_due')]
            : list.map((o) => '${o.no}  ·  ${store.customerById(o.customerId)?.name ?? ''}  ·  ${dateText(o.dueDate, 'en')}').toList()),
      ];
    }

    if (_has(q, ['kitne orders', 'how many orders', 'order summary', 'کتنے آرڈر'])) {
      final n = store.orders.where((o) => o.orderDate.year == today.year && o.orderDate.month == today.month).length;
      return [card(tr('ai_orders_month_title'), ['$n ${tr('orders')}'])];
    }

    if (_has(q, ['total outstanding', 'outstanding', 'total dues', 'kul udhaar', 'kul baqaya', 'sab ka baqaya', 'کل ادھار', 'سب کا بقایا']) ||
        (_has(q, ['kul', 'total', 'کل']) && _has(q, ['baqi', 'baqaya', 'udhaar', 'owe', 'ادھار', 'باقی', 'بقایا']))) {
      final rows = <MapEntry<Customer, int>>[];
      for (final c in store.active) {
        final b = store.customerBalance(c.id);
        if (b > 0) rows.add(MapEntry<Customer, int>(c, b));
      }
      rows.sort((a, b) => b.value.compareTo(a.value));
      return [
        card(tr('ai_outstanding_title'), [
          '${tr('outstanding')}: ${pkr(store.outstanding)}',
          for (final r in rows.take(3)) '${r.key.name}: ${pkr(r.value)}',
        ]),
      ];
    }

    final dueWords = _has(q, [
      'ready', 'tayyar', 'taiyar', 'kapre', 'kapray', 'kapde', 'due', 'deliver', 'orders', 'order', 'dene', 'تیار', 'کپڑے', 'آرڈر', 'دینے',
    ]);
    final customers = _findCustomers(q, store);
    if (customers.isEmpty && dueWords) {
      if (_has(q, ['kal', 'tomorrow', 'کل'])) {
        return [_dueCard(store, tr, tr('ai_due_tomorrow'), [today.add(const Duration(days: 1))])];
      }
      if (_has(q, ['aaj', 'today', 'آج'])) {
        return [_dueCard(store, tr, tr('ai_due_today'), [today])];
      }
      if (_has(q, ['hafte', 'week', 'ہفتے'])) {
        return [
          _dueCard(store, tr, tr('ai_due_week'), [for (int i = 0; i <= 7; i++) today.add(Duration(days: i))]),
        ];
      }
    }

    // ---- intents that need a customer ----
    final needsCustomer = _has(q, [
      'baqi', 'baki', 'baqaya', 'owe', 'balance', 'remaining', 'udhaar', 'zimme', 'hisab', 'ادھار', 'باقی', 'بقایا', 'ذمے', 'حساب',
      'naap', 'measurement', 'measurements', 'size', 'پیمائش', 'ناپ',
      'naya order', 'new order', 'order bana', 'order banao', 'نیا آرڈر',
      'diye', 'diya', 'paid', 'received', 'mile', 'bheje', 'jama', 'دیے', 'دیئے', 'ملے', 'بھیجے', 'جمع',
      'detail', 'details', 'number', 'phone', 'address', 'info', 'تفصیل', 'فون', 'پتہ',
      'orders', 'order', 'آرڈر', 'last order', 'latest order', 'aakhri', 'آخری',
    ]);
    if (!needsCustomer) return [_fallback(tr)];

    if (customers.isEmpty) {
      return [ChatMsg(fromUser: false, text: tr('ai_customer_not_found'))];
    }
    if (customers.length > 1) {
      return [
        ChatMsg(
          fromUser: false,
          text: tr('ai_pick_customer'),
          chips: [for (final c in customers.take(5)) ChipAction('${c.name} (${c.code})', '$raw ${c.code}')],
        ),
      ];
    }
    final c = customers.first;

    // record payment (needs confirmation)
    final payWords = _has(q, ['diye', 'diya', 'paid', 'received', 'mile', 'bheje', 'jama', 'دیے', 'دیئے', 'ملے', 'بھیجے', 'جمع', 'record']);
    final amt = _amount(q.replaceAll(RegExp(r'c-\d{5}'), ''));
    if (payWords && amt != null) {
      PayMethod m = PayMethod.cash;
      if (_has(q, ['easypaisa', 'easy paisa', 'ایزی'])) m = PayMethod.easypaisa;
      if (_has(q, ['jazzcash', 'jazz cash', 'جاز'])) m = PayMethod.jazzcash;
      Order? target;
      for (final o in store.ordersOf(c.id).reversed) {
        if (o.status != OrderStatus.cancelled && store.orderBalance(o) > 0) {
          target = o;
          break;
        }
      }
      return [
        ChatMsg(
          fromUser: false,
          title: tr('ai_confirm_payment'),
          draft: PaymentDraft(customer: c, amount: amt, method: m, order: target),
        ),
      ];
    }

    if (_has(q, ['naya order', 'new order', 'order bana', 'order banao', 'نیا آرڈر'])) {
      return [
        ChatMsg(
          fromUser: false,
          title: tr('ai_draft_order'),
          lines: [c.name],
          openOrderFor: c,
        ),
      ];
    }

    if (_has(q, ['baqi', 'baki', 'baqaya', 'owe', 'balance', 'remaining', 'udhaar', 'zimme', 'hisab', 'ادھار', 'باقی', 'بقایا', 'ذمے', 'حساب'])) {
      final b = store.customerBalance(c.id);
      return [
        card('${tr('balance')}: ${c.name}', [
          balanceText2(tr, b),
          for (final o in store.ordersOf(c.id))
            if (o.status != OrderStatus.cancelled && store.orderBalance(o) != 0)
              '${o.no}: ${pkr(store.orderBalance(o))}',
        ]),
      ];
    }

    if (_has(q, ['naap', 'measurement', 'measurements', 'size', 'پیمائش', 'ناپ'])) {
      final lines = <String>[];
      for (final p in c.persons) {
        for (final g in kGarments) {
          final m = store.latestMeasurement(p.id, g.key);
          if (m == null) continue;
          final first = g.fields
              .where((f) => m.values.containsKey(f.key))
              .take(4)
              .map((f) => '${f.ru} ${inchText(m.values[f.key]!)}')
              .join(', ');
          lines.add('${p.name} · ${g.ru} v${m.version}: $first');
        }
      }
      return [card('${tr('measurements')}: ${c.name}', lines.isEmpty ? [tr('no_previous_measurement')] : lines)];
    }

    if (_has(q, ['last order', 'latest order', 'aakhri', 'آخری'])) {
      final list = store.ordersOf(c.id);
      if (list.isEmpty) return [card(c.name, [tr('no_orders')])];
      final o = list.first;
      return [card('${tr('ai_last_order')}: ${c.name}', ['${o.no}  ·  ${tr(statusKey(o.status))}  ·  ${pkr(o.total)}'])];
    }

    if (_has(q, ['detail', 'details', 'number', 'phone', 'address', 'info', 'تفصیل', 'فون', 'پتہ'])) {
      return [
        card(c.name, [
          '${tr('customer_id')}: ${c.code}',
          '${tr('phone')}: ${c.phone}',
          '${tr('address')}: ${c.address}',
          '${tr('balance')}: ${balanceText2(tr, store.customerBalance(c.id))}',
        ]),
      ];
    }

    final list = store.ordersOf(c.id);
    return [
      card('${tr('orders')}: ${c.name}', list.isEmpty
          ? [tr('no_orders')]
          : list.map((o) => '${o.no}  ·  ${tr(statusKey(o.status))}  ·  ${pkr(o.total)}').toList()),
    ];
  }

  static String balanceText2(String Function(String) tr, int b) {
    if (b > 0) return pkr(b);
    if (b < 0) return '${tr('credit')} ${pkr(-b)}';
    return tr('settled');
  }

  static ChatMsg _dueCard(DemoStore store, String Function(String) tr, String title, List<DateTime> days) {
    final lines = <String>[];
    for (final d in days) {
      for (final o in store.dueOn(d)) {
        lines.add('${dateText(d, 'en')}  ·  ${o.no}  ·  ${store.customerById(o.customerId)?.name ?? ''}');
      }
    }
    return ChatMsg(fromUser: false, title: title, lines: lines.isEmpty ? [tr('nothing_due')] : lines);
  }

  static ChatMsg _fallback(String Function(String) tr) {
    return ChatMsg(
      fromUser: false,
      text: tr('ai_not_understood'),
      chips: const [
        ChipAction('Aaj kitni payment aayi?', 'Aaj kitni payment aayi?'),
        ChipAction('Show overdue orders', 'Show overdue orders'),
        ChipAction('Kul kitna udhaar baqi hai?', 'Kul kitna udhaar baqi hai?'),
      ],
    );
  }
}
