import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_providers.dart';
import '../../../core/utils/money.dart';
import '../../../data/drift/app_database.dart';

class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  /// Bangla display name for an account kind (the old UI showed the raw
  /// enum name like "cash", which Bangla users could not read).
  String _kindLabel(AccountKind k) {
    switch (k) {
      case AccountKind.cash:
        return 'ক্যাশ';
      case AccountKind.bank:
        return 'ব্যাংক';
      case AccountKind.wallet:
        return 'ওয়ালেট';
      case AccountKind.other:
        return 'অন্যান্য';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsStreamProvider);
    final balances = ref.watch(accountBalancesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('অ্যাকাউন্ট')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-accounts',
        onPressed: () => _showAdd(context, ref),
        child: const Icon(Icons.add),
      ),
      body: accounts.when(
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('কোনো অ্যাকাউন্ট নেই। ক্যাশ, ব্যাংক বা ওয়ালেট যোগ করুন।'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final a = list[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: Text(a.name),
                  subtitle: Text(
                    '${_kindLabel(a.kind)} • ব্যালেন্স ${formatBdtMinor(balances.valueOrNull?[a.id] ?? a.openingBalanceMinor)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.archive_outlined),
                    onPressed: () async {
                      await ref.read(accountsRepositoryProvider).archive(a.id);
                      ref.invalidate(totalBalanceProvider);
                      ref.invalidate(accountBalancesProvider);
                    },
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('সমস্যা: $e')),
      ),
    );
  }

  Future<void> _showAdd(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final openingCtrl = TextEditingController(text: '0');
    AccountKind kind = AccountKind.cash;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setS) {
            return AlertDialog(
              title: const Text('অ্যাকাউন্ট যোগ করুন'),
              content: SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'নাম', hintText: 'যেমন ক্যাশ, বিকাশ'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<AccountKind>(
                    initialValue: kind,
                    decoration: const InputDecoration(labelText: 'ধরন'),
                    items: AccountKind.values
                        .map((k) => DropdownMenuItem(value: k, child: Text(_kindLabel(k))))
                        .toList(),
                    onChanged: (v) => setS(() => kind = v ?? AccountKind.cash),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: openingCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: const InputDecoration(labelText: 'প্রাথমিক ব্যালেন্স (৳)'),
                  ),
                ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('বাতিল'),
                ),
                FilledButton(
                  onPressed: () async {
                    final n = nameCtrl.text.trim();
                    if (n.isEmpty) return;
                    final raw = openingCtrl.text.trim();
                    final openingMinor = raw.isEmpty ? 0 : parseBdtToMinor(raw);
                    if (openingMinor == null) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('সঠিক প্রাথমিক ব্যালেন্স লিখুন')),
                      );
                      return;
                    }
                    await ref.read(accountsRepositoryProvider).create(
                          name: n,
                          kind: kind,
                          openingBalanceMinor: openingMinor,
                        );
                    ref.invalidate(totalBalanceProvider);
                    ref.invalidate(accountBalancesProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('সেভ'),
                ),
              ],
            );
          },
        );
      },
    );
    // NOTE: no dispose() here — showDialog's future resolves when the pop
    // starts; disposing before the exit animation finishes throws
    // "controller used after being disposed" (red screen in debug builds).
  }
}