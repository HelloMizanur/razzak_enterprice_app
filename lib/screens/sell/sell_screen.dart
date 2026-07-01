import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});
  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddSheet(context, prov),
        icon: const Icon(Icons.add),
        label: const Text('Add Sale', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: StreamBuilder<List<Sale>>(
        stream: prov.db.streamSales(),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final all   = snap.data ?? [];
          final sales = _q.isEmpty
              ? all
              : all.where((s) =>
                  s.buyerName.toLowerCase().contains(_q.toLowerCase()) ||
                  s.productName.toLowerCase().contains(_q.toLowerCase())).toList();

          final totalRevenue = all.fold(0.0, (s, x) => s + x.totalAmount);
          final totalDue     = all.fold(0.0, (s, x) => s + x.dueAmount);

          return Column(children: [
            // ── Summary bar ──
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(children: [
                _sum('Total Revenue', fCurrency(totalRevenue), AppTheme.success),
                _divider(),
                _sum('Total Due', fCurrency(totalDue), AppTheme.error),
                _divider(),
                _sum('Records', '${all.length}', AppTheme.primary),
              ]),
            ),

            // ── Search ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Search by buyer or product…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.border)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),

            // ── List ──
            Expanded(
              child: sales.isEmpty
                  ? const EmptyState(icon: Icons.point_of_sale_outlined,
                        title: 'No Sales Yet', body: 'Tap the button below to add a sale')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      itemCount: sales.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) => _SaleTile(
                        sale: sales[i], prov: prov,
                        onCollect: () => _collectDue(ctx, sales[i], prov),
                      ),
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

  Future<void> _collectDue(BuildContext ctx, Sale sale, AppProvider prov) async {
    final ctrl = TextEditingController(text: sale.dueAmount.toStringAsFixed(0));
    final ok   = await showDialog<bool>(
      context: ctx,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Collect Due'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Due from ${sale.buyerName}: ${fCurrency(sale.dueAmount)}'),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Amount to Collect',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true),
              child: Text(prov.isOwner ? 'Collect' : 'Submit for Approval')),
        ],
      ),
    );
    if (ok != true || !ctx.mounted) return;
    final amount = double.tryParse(ctrl.text) ?? 0;
    if (amount <= 0) return;

    if (prov.isOwner) {
      await prov.db.ownerCollectDue(
        refId: sale.id, refType: 'sale', amount: amount,
        uid: prov.user!.uid, uname: prov.user!.name, partyName: sale.buyerName,
      );
      if (ctx.mounted) showSuccess(ctx, 'Due collected!');
    } else {
      await prov.db.submitDueCollection(DueCollection(
        id: '', referenceId: sale.id, referenceType: 'sale',
        partyName: sale.buyerName, amount: amount,
        status: 'pending_owner_approval',
        collectedBy: prov.user!.uid, collectedByName: prov.user!.name,
        collectedAt: DateTime.now(),
      ));
      if (ctx.mounted) showSuccess(ctx, 'Submitted for owner approval');
    }
  }

  void _openAddSheet(BuildContext ctx, AppProvider prov) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddSaleSheet(prov: prov),
    );
  }
}

// ── Sale Tile ─────────────────────────────────────────────────
class _SaleTile extends StatelessWidget {
  final Sale sale;
  final AppProvider prov;
  final VoidCallback onCollect;
  const _SaleTile({required this.sale, required this.prov, required this.onCollect});

  @override
  Widget build(BuildContext context) {
    final pending = sale.isPendingEdit || sale.isPendingDelete;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pending ? AppTheme.pending.withAlpha(10) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pending ? AppTheme.pending : AppTheme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Row 1 - name + badges
        Row(children: [
          Expanded(child: Text(sale.buyerName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
          PayBadge(status: sale.paymentStatus),
          if (pending) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppTheme.pending.withAlpha(30), borderRadius: BorderRadius.circular(8)),
              child: const Text('Pending', style: TextStyle(color: AppTheme.pending, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ],
        ]),
        const SizedBox(height: 8),

        // Row 2 - meta chips
        Wrap(spacing: 6, children: [
          _chip(Icons.inventory_2_outlined, sale.productName),
          _chip(Icons.scale_outlined, 'Qty: ${sale.quantity.toStringAsFixed(0)}'),
          _chip(Icons.calendar_today_outlined, fDate(sale.date)),
          _chip(Icons.person_outline, sale.createdByName),
        ]),
        const SizedBox(height: 8),
        const Divider(height: 1),
        const SizedBox(height: 8),

        // Row 3 - amounts + actions
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Total: ${fCurrency(sale.totalAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            if (sale.dueAmount > 0)
              Text('Due: ${fCurrency(sale.dueAmount)}',
                  style: const TextStyle(color: AppTheme.error, fontSize: 12, fontWeight: FontWeight.w500)),
          ])),
          // Collect due button
          if (sale.dueAmount > 0 && !pending)
            TextButton.icon(
              onPressed: onCollect,
              icon: const Icon(Icons.payment_rounded, size: 16),
              label: const Text('Collect Due', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
            ),
          // Owner approve pending
          if (prov.isOwner && pending)
            TextButton.icon(
              onPressed: () async {
                await prov.db.approveSaleChange(
                    sale.id, sale.isPendingDelete, prov.user!.uid, prov.user!.name);
              },
              icon: const Icon(Icons.check_circle_outline, size: 16),
              label: Text(sale.isPendingDelete ? 'Approve Delete' : 'Approve Edit',
                  style: const TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(foregroundColor: AppTheme.success),
            ),
          // Menu
          if (!pending)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20, color: AppTheme.textMuted),
              onSelected: (v) => _onMenu(context, v),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ]),

        // Due date & note
        if (sale.note != null && sale.note!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('📝 ${sale.note}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ],
        if (sale.dueDate != null) ...[
          const SizedBox(height: 2),
          Text('📅 Due by: ${fDate(sale.dueDate!)}',
              style: const TextStyle(color: AppTheme.error, fontSize: 11)),
        ],
      ]),
    );
  }

  Widget _chip(IconData icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 11, color: AppTheme.textMuted),
    const SizedBox(width: 3),
    Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
  ]);

  void _onMenu(BuildContext ctx, String action) async {
    if (action == 'delete') {
      final ok = await confirmDialog(ctx, title: 'Delete Sale', message: 'Delete this sale record?');
      if (ok && ctx.mounted) {
        await prov.db.deleteSale(
            sale.id, sale.productName, prov.user!.uid, prov.user!.name, prov.isManager);
        if (ctx.mounted) showSuccess(ctx, prov.isManager ? 'Delete request sent' : 'Sale deleted');
      }
    }
  }
}

// ── Add Sale Bottom Sheet ─────────────────────────────────────
class _AddSaleSheet extends StatefulWidget {
  final AppProvider prov;
  const _AddSaleSheet({required this.prov});
  @override
  State<_AddSaleSheet> createState() => _AddSaleSheetState();
}

class _AddSaleSheetState extends State<_AddSaleSheet> {
  final _form    = GlobalKey<FormState>();
  final _buyer   = TextEditingController();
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
    _qty.addListener(_recalc);
    _price.addListener(_recalc);
    _other.addListener(_recalc);
  }

  void _recalc() => setState(() {});

  double get _total {
    final q = double.tryParse(_qty.text) ?? 0;
    final p = double.tryParse(_price.text) ?? 0;
    final o = double.tryParse(_other.text) ?? 0;
    return q * p + o;
  }

  @override
  void dispose() {
    _buyer.dispose(); _qty.dispose(); _price.dispose();
    _other.dispose(); _paid.dispose(); _note.dispose(); _dueDate.dispose();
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
      case 'paid':    paid = total; break;
      case 'due':     paid = 0; break;
      default:        paid = double.tryParse(_paid.text) ?? 0;
    }

    DateTime? dd;
    if (_dueDate.text.isNotEmpty) {
      try { dd = DateFormat('dd/MM/yyyy').parse(_dueDate.text); } catch (_) {}
    }

    final sale = Sale(
      id: '', productId: _productId!, productName: _productName!,
      buyerName: _buyer.text.trim(),
      quantity: double.tryParse(_qty.text) ?? 0,
      sellingPrice: double.tryParse(_price.text) ?? 0,
      otherCost: double.tryParse(_other.text) ?? 0,
      totalAmount: total, paymentStatus: _payStatus,
      paidAmount: paid,
      note: _note.text.isEmpty ? null : _note.text,
      dueDate: dd, date: DateTime.now(),
      createdBy: user.uid, createdByName: user.name,
    );

    try {
      await widget.prov.db.addSale(sale, user.name);
      if (mounted) { Navigator.pop(context); showSuccess(context, 'Sale added!'); }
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
        _header('Add New Sale'),
        Expanded(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const AutoDateRow(),
                const SizedBox(height: 14),

                // Buyer
                AppField(label: 'Buyer Name', ctrl: _buyer,
                    prefix: Icons.person_outline,
                    validator: (v) => v!.isEmpty ? 'Required' : null),
                const SizedBox(height: 14),

                // Product dropdown
                _ProductDropdown(
                  prov: widget.prov,
                  value: _productId,
                  onChanged: (id, name) => setState(() { _productId = id; _productName = name; }),
                ),
                const SizedBox(height: 14),

                Row(children: [
                  Expanded(child: AppField(label: 'Quantity', ctrl: _qty,
                      keyType: TextInputType.number, prefix: Icons.scale_outlined,
                      validator: (v) => v!.isEmpty ? 'Required' : null)),
                  const SizedBox(width: 12),
                  Expanded(child: AppField(label: 'Selling Price (৳)', ctrl: _price,
                      keyType: TextInputType.number, prefix: Icons.attach_money_rounded,
                      validator: (v) => v!.isEmpty ? 'Required' : null)),
                ]),
                const SizedBox(height: 14),

                AppField(label: 'Other Costs (৳)', ctrl: _other,
                    keyType: TextInputType.number, prefix: Icons.add_circle_outline),
                const SizedBox(height: 14),

                TotalRow(total: _total),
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
                  AppField(label: 'Note', ctrl: _note,
                      prefix: Icons.note_alt_outlined, maxLines: 2),
                  const SizedBox(height: 14),
                  AppField(
                    label: 'Due Date (dd/mm/yyyy)',
                    ctrl: _dueDate,
                    prefix: Icons.event_outlined,
                    readOnly: true,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        _dueDate.text = DateFormat('dd/MM/yyyy').format(picked);
                      }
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
                        : const Text('Save Sale', style: TextStyle(fontSize: 15)),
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

// ── Product Dropdown (reusable) ───────────────────────────────
class _ProductDropdown extends StatelessWidget {
  final AppProvider prov;
  final String? value;
  final void Function(String id, String name) onChanged;
  const _ProductDropdown({required this.prov, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Product>>(
      stream: prov.db.streamProducts(),
      builder: (_, snap) {
        final products = snap.data ?? [];
        return DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Select Product',
            prefixIcon: const Icon(Icons.inventory_2_outlined, size: 20),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.border)),
            filled: true, fillColor: Colors.white,
          ),
          items: products.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
          onChanged: (id) {
            if (id != null) {
              final name = products.firstWhere((p) => p.id == id).name;
              onChanged(id, name);
            }
          },
          validator: (v) => v == null ? 'Select a product' : null,
        );
      },
    );
  }
}

// ── Shared sheet widgets ──────────────────────────────────────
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
