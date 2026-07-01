import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key});
  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _AddPurchaseSheet(prov: prov),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Purchase', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: StreamBuilder<List<Purchase>>(
        stream: prov.db.streamPurchases(),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final all  = snap.data ?? [];
          final list = _q.isEmpty
              ? all
              : all.where((p) => p.productName.toLowerCase().contains(_q.toLowerCase())).toList();

          final totalCost = all.fold(0.0, (s, x) => s + x.totalCost);
          final totalDue  = all.fold(0.0, (s, x) => s + x.dueAmount);

          return Column(children: [
            // Summary
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(children: [
                _sum('Total Cost', fCurrency(totalCost), AppTheme.primary),
                _divider(),
                _sum('Total Due', fCurrency(totalDue), AppTheme.error),
                _divider(),
                _sum('Records', '${all.length}', AppTheme.secondary),
              ]),
            ),

            // Search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Search by product…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true, fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.border)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),

            // List
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.shopping_cart_outlined,
                        title: 'No Purchases Yet', body: 'Tap the button below to add a purchase')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) => _PurchaseTile(purchase: list[i], prov: prov),
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _sum(String label, String value, Color color) => Expanded(
    child: Column(children: [
      Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color)),
      Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted), textAlign: TextAlign.center),
    ]),
  );

  Widget _divider() => Container(width: 1, height: 32, color: AppTheme.border);
}

// ── Purchase Tile ─────────────────────────────────────────────
class _PurchaseTile extends StatelessWidget {
  final Purchase purchase;
  final AppProvider prov;
  const _PurchaseTile({required this.purchase, required this.prov});

  @override
  Widget build(BuildContext context) {
    final pending = purchase.isPendingEdit || purchase.isPendingDelete;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pending ? AppTheme.pending.withAlpha(10) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pending ? AppTheme.pending : AppTheme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.primary.withAlpha(20), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.shopping_cart_outlined, color: AppTheme.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(purchase.productName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            Text('${fDate(purchase.date)} • ${purchase.createdByName}',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            PayBadge(status: purchase.paymentStatus),
            if (pending) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: AppTheme.pending.withAlpha(30), borderRadius: BorderRadius.circular(6)),
                child: const Text('Pending', style: TextStyle(color: AppTheme.pending, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
            ],
          ]),
        ]),
        const SizedBox(height: 10),

        // Chips
        Wrap(spacing: 6, children: [
          _chip('Qty: ${purchase.quantity.toStringAsFixed(0)}'),
          _chip('Price: ${fCurrency(purchase.buyingPrice)}'),
          _chip('Total: ${fCurrency(purchase.totalCost)}'),
          if (purchase.otherCost > 0) _chip('Other: ${fCurrency(purchase.otherCost)}'),
        ]),

        if (purchase.dueAmount > 0) ...[
          const SizedBox(height: 6),
          Text('Due: ${fCurrency(purchase.dueAmount)}',
              style: const TextStyle(color: AppTheme.error, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
        if (purchase.note != null && purchase.note!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('📝 ${purchase.note}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ],
        if (purchase.dueDate != null) ...[
          const SizedBox(height: 2),
          Text('📅 Due by: ${fDate(purchase.dueDate!)}',
              style: const TextStyle(color: AppTheme.error, fontSize: 11)),
        ],

        // Actions
        if (prov.isOwner && pending) ...[
          const Divider(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton.icon(
              onPressed: () async {
                await prov.db.approvePurchaseChange(
                    purchase.id, purchase.isPendingDelete, prov.user!.uid, prov.user!.name);
              },
              icon: const Icon(Icons.check_circle_outline, size: 16),
              label: Text(purchase.isPendingDelete ? 'Approve Delete' : 'Approve Edit',
                  style: const TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(foregroundColor: AppTheme.success),
            ),
          ]),
        ],

        if (!pending) ...[
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20, color: AppTheme.textMuted),
              onSelected: (v) => _onMenu(context, v),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _chip(String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: AppTheme.bgPage, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppTheme.border)),
    child: Text(t, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
  );

  void _onMenu(BuildContext ctx, String action) async {
    if (action == 'delete') {
      final ok = await confirmDialog(ctx, title: 'Delete Purchase', message: 'Delete this purchase record?');
      if (ok && ctx.mounted) {
        await prov.db.deletePurchase(
            purchase.id, purchase.productName, prov.user!.uid, prov.user!.name, prov.isManager);
        if (ctx.mounted) showSuccess(ctx, prov.isManager ? 'Delete request sent' : 'Purchase deleted');
      }
    }
  }
}

// ── Add Purchase Bottom Sheet ─────────────────────────────────
class _AddPurchaseSheet extends StatefulWidget {
  final AppProvider prov;
  const _AddPurchaseSheet({required this.prov});
  @override
  State<_AddPurchaseSheet> createState() => _AddPurchaseSheetState();
}

class _AddPurchaseSheetState extends State<_AddPurchaseSheet> {
  final _form    = GlobalKey<FormState>();
  final _qty     = TextEditingController();
  final _price   = TextEditingController();
  final _other   = TextEditingController(text: '0');
  final _paid    = TextEditingController();
  final _note    = TextEditingController();
  final _dueDate = TextEditingController();

  String? _productId;
  String? _productName;
  String  _payStatus = 'paid';
  bool    _busy = false;

  @override
  void initState() {
    super.initState();
    _qty.addListener(_r); _price.addListener(_r); _other.addListener(_r);
  }

  void _r() => setState(() {});

  double get _total {
    final q = double.tryParse(_qty.text) ?? 0;
    final p = double.tryParse(_price.text) ?? 0;
    final o = double.tryParse(_other.text) ?? 0;
    return q * p + o;
  }

  @override
  void dispose() {
    _qty.dispose(); _price.dispose(); _other.dispose();
    _paid.dispose(); _note.dispose(); _dueDate.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_productId == null) { showError(context, 'Please select a product'); return; }
    setState(() => _busy = true);

    final user  = widget.prov.user!;
    final total = _total;
    double paid;
    switch (_payStatus) {
      case 'paid':  paid = total; break;
      case 'due':   paid = 0; break;
      default:      paid = double.tryParse(_paid.text) ?? 0;
    }

    DateTime? dd;
    if (_dueDate.text.isNotEmpty) {
      try { dd = DateFormat('dd/MM/yyyy').parse(_dueDate.text); } catch (_) {}
    }

    final purchase = Purchase(
      id: '', productId: _productId!, productName: _productName!,
      quantity: double.tryParse(_qty.text) ?? 0,
      buyingPrice: double.tryParse(_price.text) ?? 0,
      otherCost: double.tryParse(_other.text) ?? 0,
      totalCost: total, paymentStatus: _payStatus,
      paidAmount: paid,
      note: _note.text.isEmpty ? null : _note.text,
      dueDate: dd, date: DateTime.now(),
      createdBy: user.uid, createdByName: user.name,
    );

    try {
      await widget.prov.db.addPurchase(purchase, user.name);
      if (mounted) { Navigator.pop(context); showSuccess(context, 'Purchase added!'); }
    } catch (e) {
      if (mounted) showError(context, e.toString());
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.93,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [
        _handle(),
        _header('Add New Purchase'),
        Expanded(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const AutoDateRow(),
                const SizedBox(height: 14),

                // Product
                StreamBuilder<List<Product>>(
                  stream: widget.prov.db.streamProducts(),
                  builder: (_, snap) {
                    final products = snap.data ?? [];
                    return DropdownButtonFormField<String>(
                      value: _productId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Select Product',
                        prefixIcon: const Icon(Icons.inventory_2_outlined, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppTheme.border)),
                        filled: true, fillColor: Colors.white,
                      ),
                      items: products.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                      onChanged: (id) {
                        if (id != null) {
                          setState(() {
                            _productId   = id;
                            _productName = products.firstWhere((p) => p.id == id).name;
                          });
                        }
                      },
                      validator: (v) => v == null ? 'Select a product' : null,
                    );
                  },
                ),
                const SizedBox(height: 14),

                Row(children: [
                  Expanded(child: AppField(label: 'Quantity', ctrl: _qty,
                      keyType: TextInputType.number, prefix: Icons.scale_outlined,
                      validator: (v) => v!.isEmpty ? 'Required' : null)),
                  const SizedBox(width: 12),
                  Expanded(child: AppField(label: 'Buying Price (৳)', ctrl: _price,
                      keyType: TextInputType.number, prefix: Icons.attach_money_rounded,
                      validator: (v) => v!.isEmpty ? 'Required' : null)),
                ]),
                const SizedBox(height: 14),

                AppField(label: 'Other Costs (৳)', ctrl: _other,
                    keyType: TextInputType.number, prefix: Icons.add_circle_outline),
                const SizedBox(height: 14),

                TotalRow(total: _total, color: AppTheme.primary),
                const SizedBox(height: 16),

                const Text('Payment Status', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                PaymentSelector(selected: _payStatus, onChanged: (s) => setState(() => _payStatus = s)),

                if (_payStatus == 'partial') ...[
                  const SizedBox(height: 14),
                  AppField(label: 'Amount Paid (৳)', ctrl: _paid,
                      keyType: TextInputType.number, prefix: Icons.payments_outlined,
                      validator: (v) => _payStatus == 'partial' && (v == null || v.isEmpty) ? 'Required' : null),
                ],

                if (_payStatus != 'paid') ...[
                  const SizedBox(height: 14),
                  AppField(label: 'Note', ctrl: _note, prefix: Icons.note_alt_outlined, maxLines: 2),
                  const SizedBox(height: 14),
                  AppField(
                    label: 'Due Date (dd/mm/yyyy)', ctrl: _dueDate,
                    prefix: Icons.event_outlined, readOnly: true,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) _dueDate.text = DateFormat('dd/MM/yyyy').format(picked);
                    },
                  ),
                ],

                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Save Purchase', style: TextStyle(fontSize: 15)),
                  ),
                ),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

Widget _handle() => Container(
  margin: const EdgeInsets.only(top: 12),
  width: 40, height: 4,
  decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
);

Widget _header(String title) => Padding(
  padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
    const CloseButton(),
  ]),
);
