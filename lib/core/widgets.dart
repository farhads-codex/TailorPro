import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/demo_store.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'format.dart';

// ---------- keys / colours ----------
String statusKey(OrderStatus s) => switch (s) {
      OrderStatus.pending => 'pending',
      OrderStatus.inProgress => 'in_progress',
      OrderStatus.ready => 'ready',
      OrderStatus.collected => 'collected',
      OrderStatus.cancelled => 'cancelled',
    };

String categoryKey(OrderCategory c) => switch (c) {
      OrderCategory.normal => 'normal',
      OrderCategory.urgent => 'urgent',
      OrderCategory.extended => 'extended',
    };

String methodKey(PayMethod m) => switch (m) {
      PayMethod.cash => 'cash',
      PayMethod.easypaisa => 'easypaisa',
      PayMethod.jazzcash => 'jazzcash',
    };

Color statusColor(OrderStatus s) => switch (s) {
      OrderStatus.pending => const Color(0xFFD97706),
      OrderStatus.inProgress => const Color(0xFF2563EB),
      OrderStatus.ready => const Color(0xFF16A34A),
      OrderStatus.collected => const Color(0xFF6B7280),
      OrderStatus.cancelled => const Color(0xFFB91C1C),
    };

const Color kRed = Color(0xFFB91C1C);
const Color kGreen = Color(0xFF15803D);
const Color kGrey = Color(0xFF6B7280);

/// "Lambai · لمبائی" - both scripts are always shown (proposal 6.3).
String biLabel(String ru, String ur, String lang) => lang == 'ur' ? '$ur  ·  $ru' : '$ru  ·  $ur';

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

InputDecoration dec(String label, {String? hint, String? prefix, String? suffix}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefix,
    suffixText: suffix,
    border: const OutlineInputBorder(),
  );
}

/// Balance colour: owes money = red, credit = green, settled = grey
Color balanceColor(int b) => b > 0 ? kRed : (b < 0 ? kGreen : kGrey);

String balanceText(BuildContext context, int b) {
  if (b > 0) return pkr(b);
  if (b < 0) return '${context.tr('credit')} ${pkr(-b)}';
  return context.tr('settled');
}

// ---------- widgets ----------
class StatusChip extends StatelessWidget {
  final OrderStatus status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final col = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: col.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: col.withAlpha(110)),
      ),
      child: Text(
        context.tr(statusKey(status)),
        style: TextStyle(color: col, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final double? width;
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.width,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: 8),
                Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(title, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const InfoRow(this.label, this.value, {super.key, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(color: kGrey))),
          Expanded(
            flex: 6,
            child: Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: valueColor)),
          ),
        ],
      ),
    );
  }
}

// ---------- customer picker (bottom sheet) ----------
Future<Customer?> pickCustomer(BuildContext context) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => const _CustomerPicker(),
  );
}

class _CustomerPicker extends StatefulWidget {
  const _CustomerPicker();

  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final results = store.search(q);
    final h = MediaQuery.of(context).size.height * 0.75;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: h,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: false,
                decoration: dec(context.tr('search_hint')).copyWith(prefixIcon: const Icon(Icons.search)),
                onChanged: (v) => setState(() => q = v),
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? Center(child: Text(context.tr('no_results')))
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (c, i) {
                        final cu = results[i];
                        return ListTile(
                          leading: CircleAvatar(child: Text(cu.name.substring(0, 1))),
                          title: Text(cu.name),
                          subtitle: Text('${cu.code}  ·  ${cu.phone}'),
                          onTap: () => Navigator.pop(context, cu),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
