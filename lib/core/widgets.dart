import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/demo_store.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import 'design.dart';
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
      OrderStatus.pending => AppColors.warning,
      OrderStatus.inProgress => AppColors.info,
      OrderStatus.ready => AppColors.success,
      OrderStatus.collected => AppColors.inkSoft,
      OrderStatus.cancelled => AppColors.danger,
    };

const Color kRed = AppColors.danger;
const Color kGreen = AppColors.success;
const Color kGrey = AppColors.inkSoft;

/// "Lambai \u00b7 \u0644\u0645\u0628\u0627\u0626\u06cc" - both scripts are always shown (proposal 6.3).
String biLabel(String ru, String ur, String lang) => lang == 'ur' ? '$ur  \u00b7  $ru' : '$ru  \u00b7  $ur';

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Borders, fill and colours come from the app theme (see theme.dart).
InputDecoration dec(String label, {String? hint, String? prefix, String? suffix}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefix,
    suffixText: suffix,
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

/// White rounded card with a soft shadow; optional tap ripple, colour or gradient.
class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;
  final bool bordered;
  final List<BoxShadow> shadows;

  const PremiumCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.onTap,
    this.color,
    this.gradient,
    this.bordered = true,
    this.shadows = AppShadows.soft,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    return Padding(
      padding: margin,
      child: Container(
        decoration: BoxDecoration(
          color: gradient == null ? (color ?? AppColors.surface) : null,
          gradient: gradient,
          borderRadius: radius,
          border: bordered ? Border.all(color: AppColors.line) : null,
          boxShadow: shadows,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Round monogram avatar (first letter, Urdu or Latin).
class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar({super.key, required this.name, this.size = 46});

  static const List<List<Color>> _palettes = [
    [AppColors.emerald700, AppColors.emerald500],
    [AppColors.goldDeep, AppColors.gold],
    [AppColors.info, Color(0xFF4F93C2)],
    [AppColors.emerald900, AppColors.emerald700],
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final letter = trimmed.isEmpty ? '?' : String.fromCharCode(trimmed.runes.first);
    final pal = _palettes[trimmed.isEmpty ? 0 : trimmed.runes.first % _palettes.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pal,
        ),
      ),
      child: Text(
        letter.toUpperCase(),
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.42),
      ),
    );
  }
}

/// Small pill showing a customer / order balance in red, green or grey.
class BalanceBadge extends StatelessWidget {
  final int balance;
  const BalanceBadge(this.balance, {super.key});

  @override
  Widget build(BuildContext context) {
    final col = balanceColor(balance);
    final soft = balance > 0 ? AppColors.dangerSoft : (balance < 0 ? AppColors.successSoft : AppColors.ivory);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(20)),
      child: Text(
        balanceText(context, balance),
        style: TextStyle(color: col, fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final OrderStatus status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final col = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: col.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(
            context.tr(statusKey(status)),
            style: TextStyle(color: col, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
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
      child: PremiumCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, fontWeight: FontWeight.w500),
            ),
          ],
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
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(gradient: AppGradients.gold, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.titleLarge),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(color: kGrey, fontWeight: FontWeight.w500))),
          Expanded(
            flex: 6,
            child: Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: valueColor)),
          ),
        ],
      ),
    );
  }
}

/// Deep-emerald header block with soft gold rings. Used on the dashboard and the lock screen.
class HeroHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double bottomRadius;
  const HeroHeader({super.key, required this.child, required this.padding, this.bottomRadius = 32});

  Widget _ring(double size, int alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold.withAlpha(alpha), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
      ),
      child: Stack(
        children: [
          PositionedDirectional(end: -50, top: -60, child: _ring(210, 90)),
          PositionedDirectional(end: -20, top: -30, child: _ring(150, 60)),
          PositionedDirectional(start: -70, bottom: -90, child: _ring(220, 50)),
          Padding(padding: padding, child: child),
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
                          leading: Avatar(name: cu.name, size: 40),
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
