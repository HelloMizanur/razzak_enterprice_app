import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _mode = 'month'; // today | month
  DateTime _ref = DateTime.now();

  bool _inPeriod(DateTime d) {
    if (_mode == 'today') {
      return d.year == _ref.year && d.month == _ref.month && d.day == _ref.day;
    }
    return d.year == _ref.year && d.month == _ref.month;
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return StreamBuilder<List<Sale>>(
      stream: prov.db.streamSales(),
      builder: (_, sSnap) => StreamBuilder<List<Purchase>>(
        stream: prov.db.streamPurchases(),
        builder: (_, pSnap) {
          if (!sSnap.hasData || !pSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final sales     = sSnap.data!.where((s) => _inPeriod(s.date)).toList();
          final purchases = pSnap.data!.where((p) => _inPeriod(p.date)).toList();

          final revenue      = sales.fold(0.0, (s, x) => s + x.totalAmount);
          final collected    = sales.fold(0.0, (s, x) => s + x.paidAmount);
          final saleDue      = sales.fold(0.0, (s, x) => s + x.dueAmount);
          final purchaseCost = purchases.fold(0.0, (s, x) => s + x.totalCost);
          final purchaseDue  = purchases.fold(0.0, (s, x) => s + x.dueAmount);
          final otherCosts   = sales.fold(0.0, (s, x) => s + x.otherCost)
                             + purchases.fold(0.0, (s, x) => s + x.otherCost);
          final netProfit    = collected - purchaseCost - otherCosts;

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Filter bar
                _FilterBar(mode: _mode, ref: _ref,
                    onModeChanged: (m) => setState(() => _mode = m),
                    onDateChanged: (d) => setState(() => _ref = d)),
                const SizedBox(height: 20),

                // KPI grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.15,
                  children: [
                    StatCard(title: 'Net Profit', value: fCurrency(netProfit),
                        icon: Icons.trending_up_rounded,
                        color: netProfit >= 0 ? AppTheme.success : AppTheme.error),
                    StatCard(title: 'Total Revenue', value: fCurrency(revenue),
                        icon: Icons.attach_money_rounded, color: AppTheme.secondary),
                    StatCard(title: 'Sales Due', value: fCurrency(saleDue),
                        icon: Icons.receipt_long_rounded, color: AppTheme.warning),
                    StatCard(title: 'Purchase Due', value: fCurrency(purchaseDue),
                        icon: Icons.shopping_cart_outlined, color: AppTheme.error),
                  ],
                ),
                const SizedBox(height: 16),

                // Secondary row
                Row(children: [
                  Expanded(child: _MiniCard('Purchase Cost', purchaseCost, AppTheme.primary)),
                  const SizedBox(width: 12),
                  Expanded(child: _MiniCard('Other Costs', otherCosts, AppTheme.textMuted)),
                ]),
                const SizedBox(height: 24),

                // Chart (month only)
                if (_mode == 'month') ...[
                  const SectionHeader(title: 'Daily Sales vs Purchase'),
                  const SizedBox(height: 12),
                  _BarChartCard(sales: sSnap.data!, purchases: pSnap.data!, ref: _ref),
                  const SizedBox(height: 24),
                ],

                // Recent sales
                SectionHeader(
                  title: 'Recent Sales',
                  trailing: Text('${sales.length} records',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                ),
                const SizedBox(height: 12),
                if (sales.isEmpty)
                  const EmptyState(icon: Icons.point_of_sale_outlined,
                      title: 'No sales this period', body: 'Switch the filter or add sales')
                else
                  ...sales.take(5).map((s) => _RecentTile(s)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String mode;
  final DateTime ref;
  final ValueChanged<String> onModeChanged;
  final ValueChanged<DateTime> onDateChanged;
  const _FilterBar({required this.mode, required this.ref, required this.onModeChanged, required this.onDateChanged});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(children: ['today', 'month'].map((m) {
            final active = mode == m;
            return Expanded(child: GestureDetector(
              onTap: () => onModeChanged(m),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? AppTheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(m == 'today' ? 'Today' : 'This Month',
                    style: TextStyle(
                        color: active ? Colors.white : AppTheme.textMuted,
                        fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ));
          }).toList()),
        ),
      ),
      if (mode == 'month') ...[
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: ref,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null) onDateChanged(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(children: [
              const Icon(Icons.calendar_month_outlined, size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(DateFormat('MMM yyyy').format(ref),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ],
    ]);
  }
}

class _MiniCard extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _MiniCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        const SizedBox(height: 4),
        Text(fCurrency(value), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: color)),
      ]),
    );
  }
}

class _BarChartCard extends StatelessWidget {
  final List<Sale> sales;
  final List<Purchase> purchases;
  final DateTime ref;
  const _BarChartCard({required this.sales, required this.purchases, required this.ref});

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(ref.year, ref.month + 1, 0).day;
    final groups = List.generate(daysInMonth, (i) {
      final day = i + 1;
      final rev = sales.where((s) => s.date.day == day && s.date.month == ref.month && s.date.year == ref.year)
          .fold(0.0, (s, x) => s + x.totalAmount) / 1000;
      final cost = purchases.where((p) => p.date.day == day && p.date.month == ref.month && p.date.year == ref.year)
          .fold(0.0, (s, x) => s + x.totalCost) / 1000;
      return BarChartGroupData(x: day, barRods: [
        BarChartRodData(toY: rev,  color: AppTheme.secondary, width: 5, borderRadius: BorderRadius.circular(3)),
        BarChartRodData(toY: cost, color: AppTheme.error.withAlpha(180), width: 5, borderRadius: BorderRadius.circular(3)),
      ]);
    });

    return Container(
      height: 190,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
      child: Column(children: [
        Row(children: [
          _dot(AppTheme.secondary, 'Revenue'),
          const SizedBox(width: 16),
          _dot(AppTheme.error.withAlpha(180), 'Purchase'),
        ]),
        const SizedBox(height: 10),
        Expanded(child: BarChart(BarChartData(
          barGroups: groups,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 18,
              getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                  style: const TextStyle(fontSize: 8, color: AppTheme.textMuted)),
            )),
          ),
        ))),
        const Text('Values in thousands (৳)', style: TextStyle(fontSize: 9, color: AppTheme.textMuted)),
      ]),
    );
  }

  Widget _dot(Color c, String label) => Row(children: [
    Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
  ]);
}

class _RecentTile extends StatelessWidget {
  final Sale s;
  const _RecentTile(this.s);
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.border)),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.secondary.withAlpha(20), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.point_of_sale_rounded, color: AppTheme.secondary, size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.buyerName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text('${s.productName} • ${fDate(s.date)}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fCurrency(s.totalAmount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          PayBadge(status: s.paymentStatus),
        ]),
      ]),
    );
  }
}
