import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/settings_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('সেটিংস')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('অ্যাকাউন্ট ম্যানেজমেন্ট'),
            subtitle: const Text('অ্যাকাউন্ট যোগ / সংরক্ষণাগার / ফিরিয়ে আনা'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/accounts'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.category_outlined),
            title: const Text('খাত ম্যানেজমেন্ট'),
            subtitle: const Text('আয় / খরচের খাত যোগ ও বদল'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/categories'),
          ),
          const Divider(height: 24),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('মুদ্রা'),
            subtitle: Text('৳ (বাংলাদেশি টাকা) — স্থির'),
          ),
          const SizedBox(height: 8),
          Text('থিম', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('সিস্টেম')),
              ButtonSegment(value: ThemeMode.light, label: Text('লাইট')),
              ButtonSegment(value: ThemeMode.dark, label: Text('ডার্ক')),
            ],
            selected: {mode},
            onSelectionChanged: (s) {
              final v = s.first;
              ref.read(themeModeProvider.notifier).state = v;
              saveThemeMode(v);
            },
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ব্যবহার গাইড'),
            subtitle: const Text('কীভাবে অ্যাপ ব্যবহার করবেন — ধাপে ধাপে দেখুন'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/guide'),
          ),
          const SizedBox(height: 16),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('অ্যাপ সম্পর্কে'),
            subtitle: Text('দৈনিক হিসাব — অফলাইন হিসাব অ্যাপ (৳, পয়সা হিসেবে সংরক্ষণ)'),
          ),
        ],
      ),
    );
  }
}