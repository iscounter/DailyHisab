import 'package:flutter/material.dart';

import '../../../data/settings_providers.dart';

/// First-launch usage guide in Bangla. Shown once automatically on the
/// dashboard; re-openable anytime from Settings (সেটিংস → ব্যবহার গাইড).
class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  static const List<(IconData, String, String)> _steps = [
    (
      Icons.account_balance_wallet_outlined,
      '১. অ্যাকাউন্ট যোগ করুন',
      'নিচের "অ্যাকাউন্ট" ট্যাবে যান → + চাপুন → নাম লিখুন (যেমন ক্যাশ, বিকাশ) → সেভ চাপুন।',
    ),
    (
      Icons.swap_horiz,
      '২. লেনদেন লিখুন',
      '"লেনদেন" ট্যাবে + চাপুন → খরচ / আয় / ট্রান্সফার বাছুন → পরিমাণ লিখুন → সেভ চাপুন।',
    ),
    (
      Icons.account_balance_outlined,
      '৩. মোট ব্যালেন্স দেখুন',
      '"হোম" পেজে সব অ্যাকাউন্টের মোট টাকা এবং এই মাসের আয়-খরচ দেখা যায়।',
    ),
    (
      Icons.pie_chart_outline,
      '৪. মাসিক বাজেট দিন',
      '"বাজেট" ট্যাবে + চাপুন → মাসের খরচের সীমা লিখুন। কত খরচ হয়েছে দাগে দেখাবে, সীমা ছাড়ালে লাল হবে।',
    ),
    (
      Icons.insights_outlined,
      '৫. বিশ্লেষণ দেখুন',
      '"বিশ্লেষণ" ট্যাবে মাসের আয়-খরচের গ্রাফ এবং কোন খাতে কত খরচ হয়েছে দেখুন।',
    ),
    (
      Icons.savings_outlined,
      '৬. সঞ্চয় রাখুন',
      'হোম পেজের উপরের ডান কোণায় সঞ্চয়ের আইকনে চাপুন → লক্ষ্য তৈরি করুন → "টাকা যোগ করুন" দিয়ে জমা করুন।',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবহার গাইড')),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        itemCount: _steps.length,
        itemBuilder: (context, i) {
          final (icon, title, desc) = _steps[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: cs.primaryContainer,
                    child: Icon(icon, color: cs.onPrimaryContainer, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(desc, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: FilledButton(
            onPressed: () async {
              await markGuideSeen();
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('শুরু করুন'),
          ),
        ),
      ),
    );
  }
}
