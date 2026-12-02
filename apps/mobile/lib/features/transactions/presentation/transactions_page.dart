import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_providers.dart';
import '../../../data/drift/app_database.dart';
import '../../../core/utils/money.dart';

class TransactionsPage extends ConsumerWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txns = ref.watch(recentTransactionsProvider);
    final accounts = ref.watch(accountsStreamProvider);
    final categories = ref.watch(categoriesStreamProvider);
    final query = ref.watch(transactionQueryProvider);
    final kindFilter = ref.watch(transactionTypeFilterProvider);
    final normalizedQuery = query.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('লেনদেন'),
        actions: [
          IconButton(
            tooltip: 'CSV এক্সপোর্ট',
            onPressed: () => _exportCsv(context, ref),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-transactions',
        onPressed: () => _openSheet(
          context,
          ref,
          accounts.valueOrNull ?? [],
          categories.valueOrNull ?? [],
        ),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => ref.read(transactionQueryProvider.notifier).state = v,
              decoration: const InputDecoration(
                hintText: 'নোট খুঁজুন…',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('সব'),
                  selected: kindFilter == null,
                  onSelected: (_) => ref.read(transactionTypeFilterProvider.notifier).state = null,
                ),
                FilterChip(
                  label: const Text('আয়'),
                  selected: kindFilter == TxnKind.income,
                  onSelected: (_) => ref
                      .read(transactionTypeFilterProvider.notifier)
                      .state = kindFilter == TxnKind.income ? null : TxnKind.income,
                ),
                FilterChip(
                  label: const Text('খরচ'),
                  selected: kindFilter == TxnKind.expense,
                  onSelected: (_) => ref
                      .read(transactionTypeFilterProvider.notifier)
                      .state = kindFilter == TxnKind.expense ? null : TxnKind.expense,
                ),
                FilterChip(
                  label: const Text('ট্রান্সফার'),
                  selected: kindFilter == TxnKind.transfer,
                  onSelected: (_) => ref
                      .read(transactionTypeFilterProvider.notifier)
                      .state = kindFilter == TxnKind.transfer ? null : TxnKind.transfer,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: txns.when(
              data: (items) {
                final filtered = items.where((t) {
                  if (kindFilter != null && t.kind != kindFilter) return false;
                  if (normalizedQuery.isEmpty) return true;
                  return t.note.toLowerCase().contains(normalizedQuery);
                }).toList();
                if (filtered.isEmpty) {
                  return const Center(child: Text('কোনো লেনদেন নেই। + চেপে যোগ করুন।'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final t = filtered[i];
                    return Dismissible(
                      key: ValueKey(t.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        color: Colors.red.shade700,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) async {
                        await ref.read(transactionsRepositoryProvider).delete(t.id);
                        ref.invalidate(monthSummaryProvider);
                        ref.invalidate(totalBalanceProvider);
                        ref.invalidate(accountBalancesProvider);
                      },
                      child: Card(
                        child: ListTile(
                          leading: Icon(_iconFor(t.kind), color: _colorFor(t.kind)),
                          title: Text(formatBdtMinor(t.amountMinor)),
                          subtitle: Text(
                            '${_labelFor(t)}\n${t.occurredAt.toLocal().toString().split('.').first}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openSheet(
                            context,
                            ref,
                            accounts.valueOrNull ?? [],
                            categories.valueOrNull ?? [],
                            existing: t,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('সমস্যা: $e')),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(TxnKind kind) {
    switch (kind) {
      case TxnKind.income:
        return Icons.north_east;
      case TxnKind.expense:
        return Icons.south_west;
      case TxnKind.transfer:
        return Icons.swap_horiz;
    }
  }

  Color _colorFor(TxnKind kind) {
    switch (kind) {
      case TxnKind.income:
        return Colors.teal;
      case TxnKind.expense:
        return Colors.red.shade700;
      case TxnKind.transfer:
        return Colors.blue;
    }
  }

  String _labelFor(Transaction t) {
    switch (t.kind) {
      case TxnKind.income:
        return 'আয়';
      case TxnKind.expense:
        return 'খরচ';
      case TxnKind.transfer:
        return 'ট্রান্সফার';
    }
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    final all = await ref.read(transactionsRepositoryProvider).getAll();
    final buf = StringBuffer(
      'kind,amount_minor,from_account,to_account,note,occurred_at\n',
    );
    for (final t in all) {
      final note = t.note.replaceAll('"', '""');
      buf.writeln(
        '${t.kind.name},${t.amountMinor},${t.fromAccountId ?? ''},'
        '${t.toAccountId ?? ''},"$note",${t.occurredAt.toIso8601String()}',
      );
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${all.length} টি লেনদেন CSV হিসেবে কপি হয়েছে')),
      );
    }
  }

  Future<void> _openSheet(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    List<Category> categories, {
    Transaction? existing,
  }) async {
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('আগে অ্যাকাউন্ট যোগ করুন (অ্যাকাউন্ট ট্যাবে যান)।')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _AddTxnSheet(
        accounts: accounts,
        categories: categories,
        existing: existing,
      ),
    );
  }
}

class _AddTxnSheet extends ConsumerStatefulWidget {
  const _AddTxnSheet({
    required this.accounts,
    required this.categories,
    this.existing,
  });
  final List<Account> accounts;
  final List<Category> categories;
  final Transaction? existing;

  @override
  ConsumerState<_AddTxnSheet> createState() => _AddTxnSheetState();
}

class _AddTxnSheetState extends ConsumerState<_AddTxnSheet> {
  late TxnKind _kind;
  String? _fromAccountId;
  String? _toAccountId;
  String? _categoryId;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  // Initialized eagerly: the add branch never set it, so reading it in build
  // threw LateInitializationError — the red screen on every "Add transaction".
  DateTime _date = DateTime.now();

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _kind = e.kind;
      _fromAccountId = _validAccountId(e.fromAccountId) ?? _pickAccountId(0);
      _toAccountId = _validAccountId(e.toAccountId) ??
          _pickAccountId(widget.accounts.length > 1 ? 1 : 0);
      _categoryId = e.categoryId;
      _date = e.occurredAt;
      _amountCtrl.text = minorToBdtInput(e.amountMinor);
      _noteCtrl.text = e.note;
    } else {
      _kind = TxnKind.expense;
      _fromAccountId = _pickAccountId(0);
      _toAccountId = _pickAccountId(widget.accounts.length > 1 ? 1 : 0);
      _pickDefaultCategory();
    }
  }

  /// Id at [index] if present, else null. Never calls `.first` on a possibly
  /// empty account list (that was a red-screen crash on fresh installs).
  String? _pickAccountId(int index) =>
      widget.accounts.length > index ? widget.accounts[index].id : null;

  /// Nulls out ids that are not in the active account list (archived or
  /// deleted), so dropdown initial values are always among the items.
  String? _validAccountId(String? id) =>
      id != null && widget.accounts.any((a) => a.id == id) ? id : null;

  void _pickDefaultCategory() {
    if (_kind == TxnKind.transfer) {
      _categoryId = null;
      return;
    }
    final want = _kind == TxnKind.income ? CategoryKind.income : CategoryKind.expense;
    final filtered = widget.categories.where((c) => c.kind == want).toList();
    if (filtered.isNotEmpty) _categoryId = filtered.first.id;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wantCat =
        _kind == TxnKind.income ? CategoryKind.income : CategoryKind.expense;
    final filteredCats = widget.categories.where((c) => c.kind == wantCat).toList();

    if (widget.accounts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Add an account first (Accounts tab), then come back to add transactions.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isEdit ? 'লেনদেন সম্পাদনা' : 'লেনদেন যোগ করুন',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SegmentedButton<TxnKind>(
              segments: const [
                ButtonSegment(value: TxnKind.expense, label: Text('খরচ')),
                ButtonSegment(value: TxnKind.income, label: Text('আয়')),
                ButtonSegment(value: TxnKind.transfer, label: Text('ট্রান্সফার')),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                _pickDefaultCategory();
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'পরিমাণ (৳)',
                hintText: 'যেমন: 500 বা 500.50',
              ),
            ),
            const SizedBox(height: 12),
            if (_kind != TxnKind.income)
              DropdownButtonFormField<String>(
                initialValue: _fromAccountId,
                decoration: InputDecoration(
                  labelText: _kind == TxnKind.transfer ? 'কোন অ্যাকাউন্ট থেকে' : 'অ্যাকাউন্ট',
                ),
                items: widget.accounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() => _fromAccountId = v!),
              ),
            if (_kind == TxnKind.transfer) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _toAccountId,
                decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্টে'),
                items: widget.accounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() => _toAccountId = v!),
              ),
            ],
            if (_kind == TxnKind.income) ...[
              DropdownButtonFormField<String>(
                initialValue: _toAccountId,
                decoration: const InputDecoration(labelText: 'অ্যাকাউন্ট'),
                items: widget.accounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() => _toAccountId = v!),
              ),
            ],
            if (_kind != TxnKind.transfer) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: filteredCats.any((c) => c.id == _categoryId)
                    ? _categoryId
                    : (filteredCats.isNotEmpty ? filteredCats.first.id : null),
                decoration: const InputDecoration(labelText: 'খাত'),
                items: filteredCats
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(labelText: 'নোট (ঐচ্ছিক)'),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('তারিখ'),
              subtitle: Text(_date.toLocal().toString().split(' ').first),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDate: _date,
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _save(context, ref),
              child: Text(_isEdit ? 'আপডেট' : 'সেভ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final minor = parseBdtToMinor(_amountCtrl.text);
    if (minor == null || minor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সঠিক পরিমাণ লিখুন (০ এর বেশি)')),
      );
      return;
    }
    if (_kind == TxnKind.transfer) {
      if (_fromAccountId == _toAccountId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ট্রান্সফারের দুই অ্যাকাউন্ট আলাদা হতে হবে')),
        );
        return;
      }
    }
    if (_kind != TxnKind.income && _fromAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('উৎস অ্যাকাউন্ট বাছুন')),
      );
      return;
    }
    if (_kind != TxnKind.expense && _toAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('গন্তব্য অ্যাকাউন্ট বাছুন')),
      );
      return;
    }

    String? effectiveCategory;
    if (_kind != TxnKind.transfer) {
      final want =
          _kind == TxnKind.income ? CategoryKind.income : CategoryKind.expense;
      final options = widget.categories.where((c) => c.kind == want).toList();
      effectiveCategory = options.any((c) => c.id == _categoryId)
          ? _categoryId
          : (options.isNotEmpty ? options.first.id : null);
      if (effectiveCategory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('আগে একটি খাত যোগ করুন।')),
        );
        return;
      }
    }

    final repo = ref.read(transactionsRepositoryProvider);
    final note = _noteCtrl.text.trim();

    if (_isEdit) {
      await repo.update(
        id: widget.existing!.id,
        kind: _kind,
        amountMinor: minor,
        fromAccountId: _kind == TxnKind.income ? null : _fromAccountId,
        toAccountId: _kind == TxnKind.expense ? null : _toAccountId,
        categoryId: effectiveCategory,
        occurredAt: _date,
        note: note,
      );
    } else {
      await repo.add(
        kind: _kind,
        amountMinor: minor,
        fromAccountId: _kind == TxnKind.income ? null : _fromAccountId,
        toAccountId: _kind == TxnKind.expense ? null : _toAccountId,
        categoryId: effectiveCategory,
        occurredAt: _date,
        note: note,
      );
    }
    ref.invalidate(monthSummaryProvider);
    ref.invalidate(totalBalanceProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(accountBalancesProvider);
    if (context.mounted) Navigator.pop(context);
  }
}