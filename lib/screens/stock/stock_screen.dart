import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  List<StockItem> _calc(List<Purchase> purchases, List<Sale> sales) {
    final map = <String, _Acc>{};
    for (final p in purchases) {
      map.putIfAbsent(p.productId, () => _Acc(p.productName));
      map[p.productId]!.addBuy(p.quantity, p.totalCost);
    }
    for (final s in sales) {
      if (map.containsKey(s.productId)) {
        map[s.productId]!.sell(s.quantity);
      }
    }
    return map.values.map((a) => StockItem(
      productId: a.id,
      productName: a.name,
      quantity: a.qty,
      avgBuyingPrice: a.avgPrice,
      totalValue: a.qty * a.avgPrice,
    )).toList()..sort((a, b) => a.productName.compareTo(b.productName));
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return StreamBuilder<List<Purchase>>(
      stream: prov.db.streamPurchases(),
      builder: (_, pSnap) => StreamBuilder<List<Sale>>(
        stream: prov.db.streamSales(),
        builder: (_, sSnap) {
          if (!pSnap.hasData || !sSnap.hasData) return const Center(child: CircularProgressIndicator());
          final stock    = _calc(pSnap.data!, sSnap.data!);
          final lowStock = stock.where((s) => s.needsReorder).toList();
          final total    = stock.fold(0.0, (s, x) => s + x.totalValue);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Summary
              Row(children: [
                Expanded(child: StatCard(title: 'Total Stock Value', value: fCurrency(total),
                    icon: Icons.warehouse_rounded, color: AppTheme.primary)),
                const SizedBox(width: 12),
                Expanded(child: StatCard(title: 'Low Stock Items', value: '${lowStock.length}',
                    icon: Icons.warning_amber_rounded, color: AppTheme.warning, sub: 'Need reorder')),
              ]),
              const SizedBox(height: 16),

              // Alert banner
              if (lowStock.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.warning.withAlpha(80)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_rounded, color: AppTheme.warning),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('⚠️ Reorder Alert', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.warning)),
                      Text(lowStock.map((s) => s.productName).join(', '),
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    ])),
                  ]),
                ),
                const SizedBox(height: 16),
              ],

              SectionHeader(title: 'Stock Overview (${stock.length} products)'),
              const SizedBox(height: 12),

              if (stock.isEmpty)
                const EmptyState(icon: Icons.inventory_outlined,
                    title: 'No Stock Data', body: 'Add purchases to track inventory')
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: stock.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _StockTile(stock[i]),
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _Acc {
  final String id = '';
  final String name;
  double qty = 0;
  double totalCost = 0;
  _Acc(this.name);
  void addBuy(double q, double cost) { qty += q; totalCost += cost; }
  void sell(double q) { qty = (qty - q).clamp(0, double.infinity); }
  double get avgPrice => qty > 0 ? totalCost / (qty + (qty == 0 ? 1 : 0)) : 0;
}

class _StockTile extends StatelessWidget {
  final StockItem item;
  const _StockTile(this.item);

  @override
  Widget build(BuildContext context) {
    final low = item.needsReorder;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: low ? AppTheme.warning.withAlpha(120) : AppTheme.border),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: (low ? AppTheme.warning : AppTheme.primary).withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(low ? Icons.warning_amber_rounded : Icons.inventory_2_rounded,
              color: low ? AppTheme.warning : AppTheme.primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 4),
          Row(children: [
            _pill('Qty: ${item.quantity.toStringAsFixed(0)}', low ? AppTheme.warning : AppTheme.secondary),
            const SizedBox(width: 6),
            _pill('Avg: ${fCurrency(item.avgBuyingPrice)}', AppTheme.textMuted),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fCurrency(item.totalValue),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppTheme.primary)),
          const Text('Stock Value', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
          if (low) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppTheme.warning.withAlpha(30), borderRadius: BorderRadius.circular(8)),
              child: const Text('Reorder Now', style: TextStyle(color: AppTheme.warning, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ],
        ]),
      ]),
    );
  }

  Widget _pill(String t, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: c.withAlpha(20), borderRadius: BorderRadius.circular(6)),
    child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w500)),
  );
}
