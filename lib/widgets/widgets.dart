import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

// ── Formatters ────────────────────────────────────────────────
String fCurrency(double v) => '৳${NumberFormat('#,##0.00').format(v)}';
String fDate(DateTime d)   => DateFormat('dd MMM yyyy').format(d);
String fDateTime(DateTime d) => DateFormat('dd MMM yyyy, hh:mm a').format(d);

// ── Stat Card ─────────────────────────────────────────────────
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? sub;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [BoxShadow(color: color.withAlpha(20), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withAlpha(25), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.w500)),
          if (sub != null) Text(sub!, style: TextStyle(fontSize: 11, color: color.withAlpha(180))),
        ],
      ),
    );
  }
}

// ── Payment Badge ─────────────────────────────────────────────
class PayBadge extends StatelessWidget {
  final String status;
  const PayBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color c, String label) = switch (status) {
      'paid'    => (AppTheme.success, 'Paid'),
      'due'     => (AppTheme.error,   'Due'),
      'partial' => (AppTheme.warning, 'Partial'),
      _         => (AppTheme.textMuted, status),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c.withAlpha(25), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
    );
  }
}

// ── App Text Field ────────────────────────────────────────────
class AppField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final TextInputType? keyType;
  final bool obscure;
  final String? Function(String?)? validator;
  final IconData? prefix;
  final Widget? suffix;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;

  const AppField({
    super.key,
    required this.label,
    required this.ctrl,
    this.keyType,
    this.obscure = false,
    this.validator,
    this.prefix,
    this.suffix,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyType,
      obscureText: obscure,
      validator: validator,
      maxLines: maxLines,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: prefix != null ? Icon(prefix, size: 20) : null,
        suffixIcon: suffix,
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        if (trailing != null) trailing!,
      ],
    );
  }
}

// ── Empty State ───────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const EmptyState({super.key, required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: AppTheme.textMuted.withAlpha(80)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textMuted)),
            const SizedBox(height: 6),
            Text(body, style: const TextStyle(fontSize: 13, color: AppTheme.textMuted), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Confirm Dialog ────────────────────────────────────────────
Future<bool> confirmDialog(BuildContext ctx, {
  required String title,
  required String message,
  String ok = 'Delete',
  Color okColor = AppTheme.error,
}) async {
  final res = await showDialog<bool>(
    context: ctx,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: okColor),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return res ?? false;
}

// ── Payment Selector ──────────────────────────────────────────
class PaymentSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;
  const PaymentSelector({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: ['paid', 'due', 'partial'].map((s) {
        final active = selected == s;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(s),
            child: Container(
              margin: EdgeInsets.only(right: s != 'partial' ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: active ? AppTheme.primary : Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: active ? AppTheme.primary : AppTheme.border),
              ),
              alignment: Alignment.center,
              child: Text(
                s[0].toUpperCase() + s.substring(1),
                style: TextStyle(
                  color: active ? Colors.white : AppTheme.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Date Auto Row ─────────────────────────────────────────────
class AutoDateRow extends StatelessWidget {
  const AutoDateRow({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withAlpha(12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withAlpha(40)),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_rounded, color: AppTheme.primary, size: 18),
          const SizedBox(width: 10),
          Text('Date: ${fDate(DateTime.now())}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primary, fontSize: 13)),
        ],
      ),
    );
  }
}

// ── Total Display ─────────────────────────────────────────────
class TotalRow extends StatelessWidget {
  final double total;
  final Color color;
  const TotalRow({super.key, required this.total, this.color = AppTheme.success});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          Text(fCurrency(total), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: color)),
        ],
      ),
    );
  }
}

// ── Snack helpers ─────────────────────────────────────────────
void showSuccess(BuildContext ctx, String msg) {
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: AppTheme.success,
  ));
}

void showError(BuildContext ctx, String msg) {
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: AppTheme.error,
  ));
}
