import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../drift/app_database.dart';

const _uuid = Uuid();

class AccountsRepository {
  AccountsRepository(this._db);
  final AppDatabase _db;

  Stream<List<Account>> watchAll() => (_db.select(_db.accounts)
        ..where((t) => t.isArchived.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();

  Future<List<Account>> getAll() => (_db.select(_db.accounts)
        ..where((t) => t.isArchived.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .get();

  /// Every account including archived ones (used by backup/restore so an
  /// export captures archived accounts too).
  Future<List<Account>> getAllIncludingArchived() =>
      (_db.select(_db.accounts)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  /// Live stream of archived accounts (archive section of the accounts page).
  Stream<List<Account>> watchArchived() => (_db.select(_db.accounts)
        ..where((t) => t.isArchived.equals(true))
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();

  Future<void> create({
    required String name,
    required AccountKind kind,
    int openingBalanceMinor = 0,
  }) async {
    await _db.into(_db.accounts).insert(AccountsCompanion.insert(
          id: _uuid.v4(),
          name: name,
          kind: kind,
          openingBalanceMinor: Value(openingBalanceMinor),
          createdAt: DateTime.now(),
        ));
  }

  Future<int> sumOpeningBalanceMinor() async {
    final q = await (_db.selectOnly(_db.accounts)
          ..addColumns([_db.accounts.openingBalanceMinor.sum()])
          ..where(_db.accounts.isArchived.equals(false)))
        .getSingle();
    return q.read(_db.accounts.openingBalanceMinor.sum()) ?? 0;
  }

  Future<void> archive(String id) async {
    await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
      const AccountsCompanion(isArchived: Value(true)),
    );
  }

  Future<void> unarchive(String id) async {
    await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
      const AccountsCompanion(isArchived: Value(false)),
    );
  }
}