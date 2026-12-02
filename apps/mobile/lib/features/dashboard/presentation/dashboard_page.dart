import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/app_providers.dart';
import '../../../core/utils/money.dart';
import '../../../data/drift/app_database.dart';
import '../../../data/settings_providers.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  @override
  void initState() {
    super.initState();
    // First launch: open the Bangla usage guide once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeOpenGuide();
    });
  }

  Future<void> _maybeOpenGuide() async {
    final seen = await isGuideSeen();
    if (!seen && mounted) context.push('/guide');
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(monthSummaryProvider);
    final totalBalance = ref.watch(totalBalanceProvider);
    final recent = ref.watch(recentTransactionsProvider);
    final accounts = ref.watch(accountsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('দৈনিক হিসাব'),
        actions: [
          IconButton(
            tooltip: 'সঞ্চয়',
            onPressed: () => context.push('/savings'),
            icon: const Icon(Icons.savings_outlined),
          ),
          IconButton(
            tooltip: 'সেটিংস',
            onPressed: () => context.go('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-dashboard',
        onPressed: () => context.go('/transactions'),
        icon: const Icon(Icons.add),
        label: const Text('যোগ করুন'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(monthSummaryProvider);
          ref.invalidate(totalBalanceProvider);
          ref.invalidate(recentTransactionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _TotalBalanceCard(balance: totalBalance),
            const SizedBox(height: 12),
            _SummaryCard(summary: summary),
            const SizedBox(height: 16),
            Text('এই মাস', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            accounts.when(
              data: (list) => Text('${list.length} টি অ্যাকাউন্ট', style: Theme.of(context).textTheme.bodyMedium),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('অ্যাকাউন্ট সমস্যা: $e'),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('সাম্প্রতিক লেনদেন', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                TextButton(onPressed: () => context.go('/transactions'), child: const Text('সব দেখুন')),
              ],
            ),
            const SizedBox(height: 8),
            recent.when(
              data: (items) {
                if (items.isEmpty) {
                  return const Card(child: Padding(padding: EdgeInsets.all(24), child: Text('এখনো কোনো লেনদেন নেই। নিচের "লেনদেন" ট্যাবে + চেপে যোগ করুন।')));
                }
                return Column(
                  children: items.take(8).map((t) => _TxnTile(txn: t)).toList(),
                );
              },
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (e, _) => Text('সমস্যা: $e'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalBalanceCard extends StatelessWidget {
  const _TotalBalanceCard({required this.balance});
  final AsyncValue<int> balance;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: balance.when(
          data: (v) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('মোট ব্যালেন্স', style: TextStyle(color: cs.onPrimary.withValues(alpha: 0.85))),
              const SizedBox(height: 6),
              Text(
                formatBdtMinor(v),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: cs.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          loading: () => const SizedBox(height: 72, child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text('ব্যালেন্স লোড করা যায়নি: $e'),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});
  final AsyncValue<({int incomeMinor, int expenseMinor})> summary;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: summary.when(
          data: (s) {
            final balance = s.incomeMinor - s.expenseMinor;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('এই মাসে সঞ্চয়', style: TextStyle(color: cs.onPrimaryContainer.withValues(alpha: 0.85))),
                const SizedBox(height: 6),
                Text(formatBdtMinor(balance), style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _mini(context, 'আয়', s.incomeMinor, cs.onPrimaryContainer)),
                    Expanded(child: _mini(context, 'খরচ', s.expenseMinor, cs.onPrimaryContainer)),
                  ],
                ),
              ],
            );
          },
          loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text('সারসংক্ষেপ লোড করা যায়নি: $e'),
        ),
      ),
    );
  }

  Widget _mini(BuildContext context, String label, int v, Color c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: c.withValues(alpha: 0.75), fontSize: 12)),
        const SizedBox(height: 4),
        Text(formatBdtMinor(v), style: TextStyle(color: c, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _TxnTile extends ConsumerWidget {
  const _TxnTile({required this.txn});
  final Transaction txn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIncome = txn.kind == TxnKind.income;
    final isTransfer = txn.kind == TxnKind.transfer;
    final color = isIncome
        ? Colors.teal
        : (isTransfer ? Colors.blue : Colors.red.shade700);
    final icon = isIncome
        ? Icons.arrow_downward
        : (isTransfer ? Icons.swap_horiz : Icons.arrow_upward);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(formatBdtMinor(txn.amountMinor), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          txn.note.isEmpty
              ? (isIncome ? 'আয়' : (isTransfer ? 'ট্রান্সফার' : 'খরচ'))
              : txn.note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text('${txn.occurredAt.month}/${txn.occurredAt.day}', style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}
