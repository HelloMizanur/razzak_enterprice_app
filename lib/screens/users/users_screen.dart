import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});
  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _form  = GlobalKey<FormState>();
  final _name  = TextEditingController();
  final _email = TextEditingController();
  final _pass  = TextEditingController();
  bool _hidePass = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _pass.dispose();
    super.dispose();
  }

  Future<void> _addManager() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);

    final prov  = context.read<AppProvider>();
    final error = await prov.createManager(_email.text, _pass.text, _name.text);

    if (mounted) {
      setState(() => _busy = false);
      if (error == null) {
        _name.clear(); _email.clear(); _pass.clear();
        showSuccess(context, 'Manager added successfully!');
      } else {
        showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Owner card ──
        _OwnerCard(prov: prov),
        const SizedBox(height: 20),

        // ── Add Manager form ──
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppTheme.secondary.withAlpha(20), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.person_add_outlined, color: AppTheme.secondary, size: 20),
                ),
                const SizedBox(width: 12),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Add New Manager', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text('Manager can add sales & purchases', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                ]),
              ]),
              const SizedBox(height: 20),

              AppField(
                label: 'Full Name', ctrl: _name,
                prefix: Icons.badge_outlined,
                validator: (v) => v!.isEmpty ? 'Enter name' : null,
              ),
              const SizedBox(height: 14),
              AppField(
                label: 'Email Address', ctrl: _email,
                keyType: TextInputType.emailAddress,
                prefix: Icons.email_outlined,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter email';
                  if (!v.contains('@')) return 'Enter a valid email';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              AppField(
                label: 'Password', ctrl: _pass,
                obscure: _hidePass,
                prefix: Icons.lock_outline_rounded,
                suffix: IconButton(
                  icon: Icon(_hidePass ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                  onPressed: () => setState(() => _hidePass = !_hidePass),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter password';
                  if (v.length < 6) return 'Minimum 6 characters';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _addManager,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.person_add_rounded),
                  label: const Text('Add Manager'),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),

        // ── Manager list ──
        StreamBuilder<List<AppUser>>(
          stream: prov.db.streamManagers(),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final managers = snap.data ?? [];
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionHeader(title: 'Managers (${managers.length})'),
              const SizedBox(height: 12),
              if (managers.isEmpty)
                const EmptyState(
                  icon: Icons.people_outline,
                  title: 'No Managers Yet',
                  body: 'Add a manager using the form above',
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: managers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _ManagerTile(
                    user: managers[i],
                    onDelete: () async {
                      final ok = await confirmDialog(ctx,
                          title: 'Remove Manager',
                          message: 'Remove "${managers[i].name}" as manager? They will lose app access.');
                      if (ok && ctx.mounted) {
                        await prov.db.deleteUser(managers[i].uid, prov.user!.uid, prov.user!.name);
                        if (ctx.mounted) showSuccess(ctx, 'Manager removed');
                      }
                    },
                  ),
                ),
            ]);
          },
        ),
        const SizedBox(height: 40),
      ]),
    );
  }
}

// ── Owner Info Card ───────────────────────────────────────────
class _OwnerCard extends StatelessWidget {
  final AppProvider prov;
  const _OwnerCard({required this.prov});

  @override
  Widget build(BuildContext context) {
    final user = prov.user!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.secondary]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: Colors.white.withAlpha(40),
          child: Text(
            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'O',
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(user.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: Colors.white.withAlpha(40), borderRadius: BorderRadius.circular(20)),
          child: const Text('👑 Owner', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

// ── Manager Tile ──────────────────────────────────────────────
class _ManagerTile extends StatelessWidget {
  final AppUser user;
  final VoidCallback onDelete;
  const _ManagerTile({required this.user, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppTheme.secondary.withAlpha(20),
          child: Text(
            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'M',
            style: const TextStyle(color: AppTheme.secondary, fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          Text(user.email, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          const SizedBox(height: 4),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppTheme.secondary.withAlpha(20), borderRadius: BorderRadius.circular(6)),
              child: const Text('🧑‍💼 Manager', style: TextStyle(fontSize: 10, color: AppTheme.secondary, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
            Text('Since ${fDate(user.createdAt)}', style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
          ]),
        ])),
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error),
          onPressed: onDelete,
          tooltip: 'Remove Manager',
        ),
      ]),
    );
  }
}
