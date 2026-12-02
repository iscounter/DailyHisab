import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dailyhisab/data/drift/app_database.dart';
import 'package:dailyhisab/data/repositories/accounts_repository.dart';

void main() {
  late AppDatabase db;
  late AccountsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = AccountsRepository(db);
  });

  tearDown(() async => db.close());

  test('archive hides an account from active reads but keeps it in getAllIncludingArchived', () async {
    await repo.create(name: 'Cash', kind: AccountKind.cash, openingBalanceMinor: 100000);
    await repo.create(name: 'Old bank', kind: AccountKind.bank, openingBalanceMinor: 50000);

    final active = await repo.getAll();
    expect(active.map((a) => a.name), ['Cash', 'Old bank']);

    final oldBank = active.firstWhere((a) => a.name == 'Old bank');
    await repo.archive(oldBank.id);

    final afterArchive = await repo.getAll();
    expect(afterArchive.map((a) => a.name), ['Cash']);

    final everything = await repo.getAllIncludingArchived();
    expect(everything.length, 2, reason: 'backup/restore must capture archived accounts too');
    expect(everything.firstWhere((a) => a.name == 'Old bank').isArchived, isTrue);
  });

  test('archived accounts are excluded from the opening-balance total', () async {
    await repo.create(name: 'Cash', kind: AccountKind.cash, openingBalanceMinor: 100000);
    await repo.create(name: 'Old bank', kind: AccountKind.bank, openingBalanceMinor: 50000);
    final all = await repo.getAll();
    await repo.archive(all.firstWhere((a) => a.name == 'Old bank').id);

    expect(await repo.sumOpeningBalanceMinor(), 100000);
  });

  test('watchArchived streams only archived accounts; unarchive restores', () async {
    await repo.create(name: 'Cash', kind: AccountKind.cash);
    await repo.create(name: 'Old wallet', kind: AccountKind.wallet);
    final all = await repo.getAll();
    await repo.archive(all.firstWhere((a) => a.name == 'Old wallet').id);

    final archived = await repo.watchArchived().first;
    expect(archived.map((a) => a.name), ['Old wallet']);
    final active = await repo.watchAll().first;
    expect(active.map((a) => a.name), ['Cash']);

    await repo.unarchive(archived.first.id);
    expect((await repo.watchArchived().first), isEmpty);
    expect((await repo.getAll()).map((a) => a.name), ['Cash', 'Old wallet']);
  });
}
