import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() { _name.dispose(); super.dispose(); }

  Future<void> _add() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final prov = context.read<AppProvider>();
    try {
      await prov.db.addProduct(_name.text.trim(), prov.user!.uid, prov.user!.name);
      _name.clear();
      if (mounted) showSuccess(context, 'Product added!');
    } catch (e) {
      if (mounted) showError(context, e.toString());
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Add form
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Add New Product', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Product will appear in sales & purchase dropdowns',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              const SizedBox(height: 16),
              AppField(
                label: 'Product Name',
                ctrl: _name,
                prefix: Icons.inventory_2_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Enter product name' : null,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _add,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.add_rounded),
                  label: const Text('Add Product'),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),

        // Product list
        StreamBuilder<List<Product>>(
          stream: prov.db.streamProducts(),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            final products = snap.data ?? [];
            if (products.isEmpty) return const EmptyState(
              icon: Icons.inventory_2_outlined, title: 'No Products Yet', body: 'Add your first product above');

            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionHeader(title: 'All Products (${products.length})'),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = products[i];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.border)),
                    child: Row(children: [
                      Container(padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: AppTheme.primary.withAlpha(20), borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.inventory_2_outlined, color: AppTheme.primary, size: 18)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        Text('Added ${fDate(p.createdAt)}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                      ])),
                      if (prov.isOwner)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppTheme.error, size: 20),
                          onPressed: () async {
                            final ok = await confirmDialog(ctx, title: 'Delete Product',
                                message: 'Delete "${p.name}"?');
                            if (ok && ctx.mounted) {
                              await prov.db.deleteProduct(p.id, p.name, prov.user!.uid, prov.user!.name);
                            }
                          },
                        ),
                    ]),
                  );
                },
              ),
            ]);
          },
        ),
      ]),
    );
  }
}
