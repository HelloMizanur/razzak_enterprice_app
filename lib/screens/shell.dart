import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../models/models.dart';
import '../widgets/widgets.dart';
import 'dashboard/dashboard_screen.dart';
import 'sell/sell_screen.dart';
import 'purchase/purchase_screen.dart';
import 'stock/stock_screen.dart';
import 'products/products_screen.dart';
import 'logs/log_screen.dart';
import 'users/users_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _idx = 0;

  List<_NavItem> _items(bool isOwner) => [
    if (isOwner) _NavItem(Icons.dashboard_rounded,     'Dashboard',  const DashboardScreen()),
    _NavItem(Icons.point_of_sale_rounded,              'Sales',      const SellScreen()),
    _NavItem(Icons.shopping_cart_rounded,              'Purchase',   const PurchaseScreen()),
    _NavItem(Icons.inventory_2_rounded,                'Stock',      const StockScreen()),
    _NavItem(Icons.add_box_rounded,                    'Products',   const ProductsScreen()),
    if (isOwner) _NavItem(Icons.history_rounded,       'Activity Log', const LogScreen()),
    if (isOwner) _NavItem(Icons.manage_accounts_rounded, 'Users',   const UsersScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final prov  = context.watch<AppProvider>();
    final items = _items(prov.isOwner);
    if (_idx >= items.length) _idx = 0;

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.storefront_rounded, size: 20),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Razzaq Enterprise', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text(prov.isOwner ? 'Owner Panel' : 'Manager Panel',
                style: const TextStyle(fontSize: 10, color: Colors.white70, fontWeight: FontWeight.w400)),
          ]),
        ]),
        actions: [
          if (prov.isOwner)
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => _showPending(context, prov),
              tooltip: 'Pending Approvals',
            ),
        ],
      ),
      drawer: _Drawer(items: items, selected: _idx, onSelect: (i) {
        setState(() => _idx = i);
        Navigator.pop(context);
      }, prov: prov),
      body: items[_idx].screen,
    );
  }

  void _showPending(BuildContext ctx, AppProvider prov) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PendingSheet(prov: prov),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final Widget screen;
  const _NavItem(this.icon, this.label, this.screen);
}

// ── Drawer ────────────────────────────────────────────────────
class _Drawer extends StatelessWidget {
  final List<_NavItem> items;
  final int selected;
  final void Function(int) onSelect;
  final AppProvider prov;

  const _Drawer({required this.items, required this.selected, required this.onSelect, required this.prov});

  @override
  Widget build(BuildContext context) {
    final user = prov.user!;
    return Drawer(
      child: Column(children: [
        // Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [AppTheme.primary, AppTheme.secondary]),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white.withAlpha(40),
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : 'R',
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            Text(user.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withAlpha(40), borderRadius: BorderRadius.circular(20)),
              child: Text(prov.isOwner ? '👑 Owner' : '🧑‍💼 Manager',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),

        // Nav items
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: items.length,
            itemBuilder: (ctx, i) {
              final active = selected == i;
              return Container(
                margin: const EdgeInsets.only(bottom: 2),
                decoration: BoxDecoration(
                  color: active ? AppTheme.primary.withAlpha(20) : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Icon(items[i].icon, color: active ? AppTheme.primary : AppTheme.textMuted, size: 22),
                  title: Text(items[i].label,
                      style: TextStyle(
                          color: active ? AppTheme.primary : AppTheme.textPrimary,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                          fontSize: 14)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () => onSelect(i),
                ),
              );
            },
          ),
        ),

        // Sign out
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppTheme.error),
            title: const Text('Sign Out', style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.w600)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onTap: () { Navigator.pop(context); prov.signOut(); },
          ),
        ),
      ]),
    );
  }
}

// ── Pending approvals sheet ───────────────────────────────────
class _PendingSheet extends StatelessWidget {
  final AppProvider prov;
  const _PendingSheet({required this.prov});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [
        Container(
          margin: const EdgeInsets.only(top: 12),
          width: 40, height: 4,
          decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
        ),
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text('Pending Approvals', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: StreamBuilder<List<DueCollection>>(
            stream: prov.db.streamDueCollections(),
            builder: (ctx, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final pending = snap.data!.where((d) => d.status == 'pending_owner_approval').toList();
              if (pending.isEmpty) {
                return const EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'All caught up!',
                  body: 'No pending approvals right now.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: pending.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx2, i) {
                  final item = pending[i];
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.pending.withAlpha(12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.pending.withAlpha(80)),
                    ),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Due from ${item.partyName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('By ${item.collectedByName} • ${fCurrency(item.amount)}',
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                      ])),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                        onPressed: () async {
                          await prov.db.approveDueCollection(item, prov.user!.uid, prov.user!.name);
                          if (ctx2.mounted) showSuccess(ctx2, 'Due approved!');
                        },
                        child: const Text('Approve', style: TextStyle(fontSize: 12)),
                      ),
                    ]),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
