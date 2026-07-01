import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  Color _color(String action) {
    if (action.contains('SALE'))     return AppTheme.secondary;
    if (action.contains('PURCHASE')) return AppTheme.primary;
    if (action.contains('DELETE'))   return AppTheme.error;
    if (action.contains('APPROVE'))  return AppTheme.success;
    if (action.contains('PRODUCT'))  return AppTheme.accent;
    if (action.contains('DUE'))      return AppTheme.warning;
    if (action.contains('USER'))     return AppTheme.pending;
    return AppTheme.textMuted;
  }

  IconData _icon(String action) {
    if (action.contains('SALE'))     return Icons.point_of_sale_rounded;
    if (action.contains('PURCHASE')) return Icons.shopping_cart_rounded;
    if (action.contains('DELETE'))   return Icons.delete_outline_rounded;
    if (action.contains('APPROVE'))  return Icons.check_circle_outline_rounded;
    if (action.contains('PRODUCT'))  return Icons.inventory_2_outlined;
    if (action.contains('DUE'))      return Icons.payment_outlined;
    if (action.contains('USER'))     return Icons.manage_accounts_outlined;
    return Icons.history_rounded;
  }

  String _label(String action) => action
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? '' : w[0] + w.substring(1).toLowerCase())
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return StreamBuilder<List<LogEntry>>(
      stream: prov.db.streamLogs(),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final logs = snap.data ?? [];
        if (logs.isEmpty) {
          return const EmptyState(
            icon: Icons.history_rounded,
            title: 'No Activity Yet',
            body: 'All actions performed in the app will appear here',
          );
        }

        // Group by date
        final Map<String, List<LogEntry>> grouped = {};
        for (final log in logs) {
          final key = fDate(log.timestamp);
          grouped.putIfAbsent(key, () => []).add(log);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: grouped.length,
          itemBuilder: (ctx, i) {
            final dateKey = grouped.keys.elementAt(i);
            final entries = grouped[dateKey]!;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Date header
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withAlpha(15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(dateKey,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primary)),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(child: Divider()),
                ]),
              ),
              ...entries.map((log) => _LogTile(
                log: log,
                color: _color(log.action),
                icon: _icon(log.action),
                label: _label(log.action),
              )),
            ]);
          },
        );
      },
    );
  }
}

class _LogTile extends StatelessWidget {
  final LogEntry log;
  final Color color;
  final IconData icon;
  final String label;
  const _LogTile({required this.log, required this.color, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withAlpha(20), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(log.description, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          const SizedBox(height: 5),
          Row(children: [
            const Icon(Icons.person_outline, size: 11, color: AppTheme.textMuted),
            const SizedBox(width: 3),
            Text(log.userName, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            const SizedBox(width: 10),
            const Icon(Icons.access_time_rounded, size: 11, color: AppTheme.textMuted),
            const SizedBox(width: 3),
            Text(fDateTime(log.timestamp), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ]),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(color: color.withAlpha(20), borderRadius: BorderRadius.circular(6)),
          child: Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}
