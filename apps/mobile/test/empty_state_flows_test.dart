// Drives the real app UI through every tab and every add flow on a fresh
// empty database. Any build-phase exception (the user's "red screen") fails
// the test with the actual stack trace.
//
// Nav layout (v6): 4 tabs — হোম / লেনদেন / রিপোর্ট / সেটিংস. Accounts and
// categories live under Settings; budgets under the Report tab; savings
// behind the home app-bar icon.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dailyhisab/app/app.dart';
import 'package:dailyhisab/data/database_providers.dart';
import 'package:dailyhisab/data/drift/app_database.dart';

void main() {
  AppDatabase? db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    final d = db;
    db = null;
    await d?.close();
  });

  Future<void> settle(WidgetTester tester, {int steps = 20}) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (!tester.binding.hasScheduledFrame) break;
    }
  }

  Future<void> launchApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db!),
        ],
        child: const DailyHisabApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> goTab(WidgetTester tester, IconData icon) async {
    await tester.tap(find.byIcon(icon).last);
    await settle(tester);
  }

  Future<void> tapAdd(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.add).last);
    await settle(tester);
  }

  Future<void> typeInto(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextField, label), text);
    await settle(tester, steps: 2);
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final btn = find.widgetWithText(FilledButton, label);
    await tester.ensureVisible(btn);
    await settle(tester, steps: 2);
    await tester.tap(btn, warnIfMissed: true);
    await settle(tester);
  }

  testWidgets('full fresh-install flow: every tab + every add flow', (tester) async {
    await launchApp(tester);

    // Bootstrap seeded defaults: expect no build exception on any tab.
    // First launch opens the Bangla guide — dismiss it once.
    await tester.tap(find.text('শুরু করুন'));
    await settle(tester);

    expect(find.text('দৈনিক হিসাব'), findsWidgets);

    // --- Txns: open add sheet (bootstrap created a Cash account) ---
    await goTab(tester, Icons.swap_horiz);
    await tapAdd(tester);
    expect(find.text('লেনদেন যোগ করুন'), findsOneWidget,
        reason: 'sheet must open; a build-phase crash aborts here');
    await typeInto(tester, 'পরিমাণ (৳)', '250');
    await tapButton(tester, 'সেভ');
    expect(find.text('৳250.00'), findsAtLeastNWidgets(1),
        reason: 'saved transaction should appear in the list');

    // --- Edit path (tap existing transaction tile) ---
    await tester.tap(find.text('৳250.00').first);
    await settle(tester);
    expect(find.text('লেনদেন সম্পাদনা'), findsOneWidget);
    await tapButton(tester, 'আপডেট');
    await settle(tester);

    // --- Settings: accounts management → add account ---
    await goTab(tester, Icons.settings_outlined);
    await tester.tap(find.text('অ্যাকাউন্ট ম্যানেজমেন্ট'));
    await settle(tester);
    await tapAdd(tester);
    await typeInto(tester, 'নাম', 'bKash');
    await typeInto(tester, 'প্রাথমিক ব্যালেন্স (৳)', '1000.5');
    await tapButton(tester, 'সেভ');
    expect(find.text('bKash'), findsAtLeastNWidgets(1));
    await tester.pageBack();
    await settle(tester);

    // --- Settings: categories management → add category ---
    await tester.tap(find.text('খাত ম্যানেজমেন্ট'));
    await settle(tester);
    await tapAdd(tester);
    await typeInto(tester, 'নাম', 'Transport');
    await tapButton(tester, 'সেভ');
    expect(find.text('Transport'), findsAtLeastNWidgets(1));
    await tester.pageBack();
    await settle(tester);

    // --- Report tab: budgets quick-access → add budget ---
    await goTab(tester, Icons.pie_chart_outline);
    await tapButton(tester, 'বাজেট');
    await settle(tester);
    await tapAdd(tester);
    await typeInto(tester, 'নাম', 'Food budget');
    await typeInto(tester, 'সীমা (৳)', '5000');
    await tapButton(tester, 'সেভ');
    expect(find.text('Food budget'), findsAtLeastNWidgets(1));
    await tester.pageBack();
    await settle(tester);

    // --- Savings: add goal (separate route — exercises the page-transition
    // heroes) ---
    await goTab(tester, Icons.dashboard_outlined);
    await tester.tap(find.byIcon(Icons.savings_outlined));
    await settle(tester);
    await tapAdd(tester);
    await typeInto(tester, 'নাম', 'Emergency fund');
    await typeInto(tester, 'লক্ষ্য (৳)', '10000');
    await tapButton(tester, 'সেভ');
    expect(find.text('Emergency fund'), findsAtLeastNWidgets(1));

    // /savings is a separate full-screen route (no shell NavigationBar) —
    // pop back to the shell before navigating tabs again.
    await tester.pageBack();
    await settle(tester);

    // --- Report + Settings render without exception ---
    await goTab(tester, Icons.pie_chart_outline);
    await settle(tester);
    await goTab(tester, Icons.settings_outlined);
    await settle(tester);
    expect(find.text('সেটিংস'), findsWidgets);

    // Close the DB before the framework tears the widget tree down: drift's
    // stream cancellation schedules zero-duration timers (markAsClosed), and
    // they must be flushed inside the test body or the teardown invariant
    // ("A Timer is still pending") fails.
    await db!.close();
    db = null;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
  });
}
