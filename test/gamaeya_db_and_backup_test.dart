import 'dart:typed_data';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/domain/exceptions/backup_exceptions.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/domain/models/backup_snapshot.dart';

class _InMemoryBackupRemoteDataSource implements BackupRemoteDataSource {
  BackupMeta? storedMeta;
  final Map<int, Uint8List> storedChunks = {};

  @override
  Future<BackupMeta?> getMeta(String uid) async => storedMeta;

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async {
    return List.generate(chunkCount, (i) => storedChunks[i] ?? Uint8List(0));
  }

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {
    storedMeta = meta;
    storedChunks.clear();
    for (int i = 0; i < chunks.length; i++) {
      storedChunks[i] = chunks[i];
    }
  }

  @override
  Stream<BackupMeta?> watchMeta(String uid) => Stream.value(storedMeta);

  @override
  Future<void> deleteBackupStrict(String uid) => deleteBackup(uid);

  @override
  Future<void> deleteBackup(String uid) async {
    storedMeta = null;
    storedChunks.clear();
  }

  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Gamaeya DB layer & Backup/Restore', () {
    test('1. Migration from schema 10 to 11 creates both tables and keeps all existing data', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE categories (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                icon TEXT NOT NULL,
                color TEXT NOT NULL,
                is_default INTEGER NOT NULL DEFAULT 0,
                is_archived INTEGER NOT NULL DEFAULT 0,
                sort_order INTEGER NOT NULL DEFAULT 0,
                created_by_ai INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL DEFAULT 0
              );
            ''');
            rawDb.execute('''
              CREATE TABLE transactions (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                amount INTEGER NOT NULL,
                description TEXT NOT NULL,
                category_id INTEGER NOT NULL REFERENCES categories(id),
                kind TEXT NOT NULL,
                source TEXT NOT NULL,
                note TEXT NULL,
                foreign_amount REAL NULL,
                foreign_currency TEXT NULL,
                created_at INTEGER NOT NULL
              );
            ''');
            rawDb.execute('''
              CREATE TABLE month_budgets (
                year_month TEXT NOT NULL PRIMARY KEY,
                amount INTEGER NOT NULL
              );
            ''');
            rawDb.execute(
              "INSERT INTO categories (id, name, icon, color, is_default, sort_order, created_at) "
              "VALUES (1, 'أكل', 'food', '#4E8B7A', 1, 1, 1716000000);",
            );
            rawDb.execute(
              "INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) "
              "VALUES (10, 25000, 'غدا', 1, 'expense', 'text', 1716000100);",
            );
            rawDb.execute(
              "INSERT INTO month_budgets (year_month, amount) VALUES ('2026-12', 4500000);",
            );
            rawDb.execute('PRAGMA user_version = 10;');
          },
        ),
      );

      // Trigger DB open + onUpgrade(10 -> 11) + beforeOpen
      final tables = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type='table';")
          .get();
      final tableNames = tables.map((r) => r.read<String>('name')).toSet();
      expect(tableNames, containsAll(['gamaeyas', 'gamaeya_payments']));

      // Existing data preserved
      final txRows = await db.select(db.transactions).get();
      expect(txRows.length, equals(1));
      expect(txRows.first.description, equals('غدا'));
      expect(txRows.first.amount, equals(25000));

      final budgetRows = await db.select(db.monthBudgets).get();
      expect(budgetRows.length, equals(1));
      expect(budgetRows.first.amount, equals(4500000));

      // Verify unique constraint on (gamaeya_id, month_number)
      final gamaeyaId = await db.into(db.gamaeyas).insert(
            GamaeyasCompanion.insert(
              name: 'جمعية الشغل',
              monthlyAmount: 1000.0,
              totalMonths: 10,
              payoutTurn: 4,
              startDate: DateTime.utc(2026, 12, 1),
              payoutAmount: 10000.0,
            ),
          );

      await db.into(db.gamaeyaPayments).insert(
            GamaeyaPaymentsCompanion.insert(
              gamaeyaId: gamaeyaId,
              monthNumber: 1,
              paidAt: DateTime.utc(2026, 12, 1),
            ),
          );

      await expectLater(
        () => db.into(db.gamaeyaPayments).insert(
              GamaeyaPaymentsCompanion.insert(
                gamaeyaId: gamaeyaId,
                monthNumber: 1,
                paidAt: DateTime.utc(2026, 12, 2),
              ),
            ),
        throwsA(anything),
      );

      await db.close();
    });

    test('2. Backup then restore keeps Gamaeyas and GamaeyaPayments exactly (counts and values)', () async {
      final remote = _InMemoryBackupRemoteDataSource();
      final repo = BackupRepositoryImpl(remote);
      final sourceDb = AppDatabase(NativeDatabase.memory());

      final startDate = DateTime.utc(2026, 12, 1);
      final createdAt = DateTime.utc(2026, 11, 30, 12, 0);
      final paidAt1 = DateTime.utc(2026, 12, 1, 15, 30);
      final paidAt2 = DateTime.utc(2027, 1, 1, 10, 0);

      // Ensure category exists & insert linked transaction
      final gamaeyaCat = await (sourceDb.select(sourceDb.categories)
            ..where((c) => c.name.equals('جمعيات')))
          .getSingle();

      final txId = await sourceDb.into(sourceDb.transactions).insert(
            TransactionsCompanion.insert(
              amount: 100000,
              description: 'قسط جمعية العيلة',
              categoryId: gamaeyaCat.id,
              kind: 'expense',
              source: 'text',
              createdAt: paidAt1,
            ),
          );

      final gamaeyaId = await sourceDb.into(sourceDb.gamaeyas).insert(
            GamaeyasCompanion.insert(
              name: 'جمعية العيلة',
              monthlyAmount: 1000.5,
              totalMonths: 12,
              payoutTurn: 5,
              startDate: startDate,
              payoutAmount: 12006.0,
              createdAt: Value(createdAt),
            ),
          );

      await sourceDb.into(sourceDb.gamaeyaPayments).insert(
            GamaeyaPaymentsCompanion.insert(
              gamaeyaId: gamaeyaId,
              monthNumber: 1,
              transactionId: Value(txId),
              paidAt: paidAt1,
            ),
          );
      await sourceDb.into(sourceDb.gamaeyaPayments).insert(
            GamaeyaPaymentsCompanion.insert(
              gamaeyaId: gamaeyaId,
              monthNumber: 2,
              paidAt: paidAt2,
            ),
          );

      expect(await repo.hasUserData(sourceDb), isTrue);
      await repo.uploadBackup(uid: 'user_gamaeya', db: sourceDb);

      // Restore into a fresh DB
      final targetDb = AppDatabase(NativeDatabase.memory());
      await repo.restoreBackup(uid: 'user_gamaeya', db: targetDb);

      final restoredGamaeyas = await targetDb.select(targetDb.gamaeyas).get();
      expect(restoredGamaeyas.length, equals(1));
      final rg = restoredGamaeyas.first;
      expect(rg.id, equals(gamaeyaId));
      expect(rg.name, equals('جمعية العيلة'));
      expect(rg.monthlyAmount, equals(1000.5));
      expect(rg.totalMonths, equals(12));
      expect(rg.payoutTurn, equals(5));
      expect(rg.startDate.toUtc(), equals(startDate));
      expect(rg.payoutAmount, equals(12006.0));
      expect(rg.createdAt.toUtc(), equals(createdAt));

      final restoredPayments = await (targetDb.select(targetDb.gamaeyaPayments)
            ..orderBy([(p) => OrderingTerm.asc(p.monthNumber)]))
          .get();
      expect(restoredPayments.length, equals(2));

      expect(restoredPayments[0].gamaeyaId, equals(gamaeyaId));
      expect(restoredPayments[0].monthNumber, equals(1));
      expect(restoredPayments[0].transactionId, equals(txId));
      expect(restoredPayments[0].paidAt.toUtc(), equals(paidAt1));

      expect(restoredPayments[1].gamaeyaId, equals(gamaeyaId));
      expect(restoredPayments[1].monthNumber, equals(2));
      expect(restoredPayments[1].transactionId, isNull);
      expect(restoredPayments[1].paidAt.toUtc(), equals(paidAt2));

      await sourceDb.close();
      await targetDb.close();
    });

    test('3. Restoring an old schemaVersion 10 backup without Gamaeya tables works and leaves them empty', () async {
      final remote = _InMemoryBackupRemoteDataSource();
      final repo = BackupRepositoryImpl(remote);
      final targetDb = AppDatabase(NativeDatabase.memory());

      // Seed local Gamaeya rows to verify restore cleanly wipes them
      final gId = await targetDb.into(targetDb.gamaeyas).insert(
            GamaeyasCompanion.insert(
              name: 'جمعية محلية قديمة',
              monthlyAmount: 500.0,
              totalMonths: 6,
              payoutTurn: 2,
              startDate: DateTime.utc(2026, 10, 1),
              payoutAmount: 3000.0,
            ),
          );
      await targetDb.into(targetDb.gamaeyaPayments).insert(
            GamaeyaPaymentsCompanion.insert(
              gamaeyaId: gId,
              monthNumber: 1,
              paidAt: DateTime.utc(2026, 10, 1),
            ),
          );

      final oldV10Snapshot = BackupSnapshot(
        schemaVersion: 10,
        createdAt: DateTime.utc(2026, 11, 1),
        tables: {
          'categories': [
            {
              'id': 1,
              'name': 'أكل',
              'icon': 'food',
              'color': '#4E8B7A',
              'is_default': 1,
              'is_archived': 0,
              'sort_order': 1,
              'created_by_ai': 0,
              'created_at': 1716000000,
            },
          ],
          'transactions': [
            {
              'id': 5,
              'amount': 12000,
              'description': 'فطار',
              'category_id': 1,
              'kind': 'expense',
              'source': 'text',
              'created_at': 1716000500,
            },
          ],
        },
      );

      final processed = isolateCompressAndChunk(oldV10Snapshot.toJson());
      await remote.uploadBackup(
        uid: 'user_v10',
        meta: BackupMeta(
          schemaVersion: 10,
          chunkCount: processed.chunks.length,
          updatedAt: DateTime.utc(2026, 11, 1),
          tableCounts: processed.tableCounts,
          contentHash: processed.contentHash,
        ),
        chunks: processed.chunks,
      );

      await repo.restoreBackup(uid: 'user_v10', db: targetDb);

      final txs = await targetDb.select(targetDb.transactions).get();
      expect(txs.length, equals(1));
      expect(txs.first.description, equals('فطار'));

      expect(await targetDb.select(targetDb.gamaeyas).get(), isEmpty);
      expect(await targetDb.select(targetDb.gamaeyaPayments).get(), isEmpty);

      await targetDb.close();
    });

    test('4. Category "جمعيات" exists after open with unique color, and existing categories are unchanged', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final cats = await (db.select(db.categories)
            ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
          .get();

      expect(cats.length, equals(24));

      final gamaeyat = cats.where((c) => c.name == 'جمعيات').toList();
      expect(gamaeyat.length, equals(1));
      expect(gamaeyat.first.icon, equals('gamaeya'));
      expect(gamaeyat.first.isDefault, isTrue);
      expect(gamaeyat.first.sortOrder, equals(24));

      final existing23 = cats.where((c) => c.name != 'جمعيات').toList();
      expect(existing23.length, equals(23));
      expect(
        existing23.any((c) => c.colorHex.toUpperCase() == gamaeyat.first.colorHex.toUpperCase()),
        isFalse,
      );

      // Spot-check first and last existing default categories kept exact order/names
      expect(existing23.first.name, equals('أكل'));
      expect(existing23.first.sortOrder, equals(1));
      expect(existing23.last.name, equals('أخرى'));
      expect(existing23.last.sortOrder, equals(23));

      await db.close();
    });

    test('5. clearAllData clears Gamaeyas and GamaeyaPayments while keeping default categories', () async {
      final db = AppDatabase(NativeDatabase.memory());

      final gId = await db.into(db.gamaeyas).insert(
            GamaeyasCompanion.insert(
              name: 'جمعية',
              monthlyAmount: 2000.0,
              totalMonths: 5,
              payoutTurn: 1,
              startDate: DateTime.utc(2026, 12, 1),
              payoutAmount: 10000.0,
            ),
          );
      await db.into(db.gamaeyaPayments).insert(
            GamaeyaPaymentsCompanion.insert(
              gamaeyaId: gId,
              monthNumber: 1,
              paidAt: DateTime.utc(2026, 12, 1),
            ),
          );

      await db.clearAllData();

      expect(await db.select(db.gamaeyas).get(), isEmpty);
      expect(await db.select(db.gamaeyaPayments).get(), isEmpty);
      expect((await db.select(db.categories).get()).length, equals(24));

      await db.close();
    });

    test('6. Migration 11 -> 12 keeps every row and backfills only unambiguous payout links', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE categories (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                icon TEXT NOT NULL,
                color TEXT NOT NULL,
                is_default INTEGER NOT NULL DEFAULT 0,
                is_archived INTEGER NOT NULL DEFAULT 0,
                sort_order INTEGER NOT NULL DEFAULT 0,
                created_by_ai INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL DEFAULT 0
              );
            ''');
            rawDb.execute('''
              CREATE TABLE transactions (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                amount INTEGER NOT NULL,
                description TEXT NOT NULL,
                category_id INTEGER NOT NULL REFERENCES categories(id),
                kind TEXT NOT NULL,
                source TEXT NOT NULL,
                note TEXT NULL,
                foreign_amount REAL NULL,
                foreign_currency TEXT NULL,
                created_at INTEGER NOT NULL
              );
            ''');
            rawDb.execute('''
              CREATE TABLE gamaeyas (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                monthly_amount REAL NOT NULL,
                total_months INTEGER NOT NULL,
                payout_turn INTEGER NOT NULL,
                start_date INTEGER NOT NULL,
                payout_amount REAL NOT NULL,
                created_at INTEGER NOT NULL DEFAULT 0
              );
            ''');
            rawDb.execute('''
              CREATE TABLE gamaeya_payments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                gamaeya_id INTEGER NOT NULL REFERENCES gamaeyas(id),
                month_number INTEGER NOT NULL,
                transaction_id INTEGER NULL REFERENCES transactions(id),
                paid_at INTEGER NOT NULL,
                UNIQUE(gamaeya_id, month_number)
              );
            ''');

            rawDb.execute(
              "INSERT INTO categories (id, name, icon, color, is_default, sort_order, created_at) "
              "VALUES (1, 'أكل', 'food', '#4E8B7A', 1, 1, 1716000000);",
            );

            // 1. Unambiguous group: unique name + 1 matching income transaction (id=101)
            rawDb.execute(
              "INSERT INTO gamaeyas (id, name, monthly_amount, total_months, payout_turn, start_date, payout_amount, created_at) "
              "VALUES (1, 'جمعية واضحة', 1000, 5, 1, 1733011200, 5000, 1733011200);",
            );
            rawDb.execute(
              "INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) "
              "VALUES (101, 500000, 'قبض جمعية جمعية واضحة', 1, 'income', 'text', 1733097600);",
            );

            // 2. Ambiguous: two groups share the same name 'جمعية مكررة' + 1 matching income tx
            rawDb.execute(
              "INSERT INTO gamaeyas (id, name, monthly_amount, total_months, payout_turn, start_date, payout_amount, created_at) "
              "VALUES (2, 'جمعية مكررة', 500, 4, 1, 1733011200, 2000, 1733011200);",
            );
            rawDb.execute(
              "INSERT INTO gamaeyas (id, name, monthly_amount, total_months, payout_turn, start_date, payout_amount, created_at) "
              "VALUES (3, 'جمعية مكررة', 500, 4, 2, 1733011200, 2000, 1733011200);",
            );
            rawDb.execute(
              "INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) "
              "VALUES (102, 200000, 'قبض جمعية جمعية مكررة', 1, 'income', 'text', 1733097600);",
            );

            // 3. Ambiguous: single group 'جمعية قبضين' with 2 matching income txs
            rawDb.execute(
              "INSERT INTO gamaeyas (id, name, monthly_amount, total_months, payout_turn, start_date, payout_amount, created_at) "
              "VALUES (4, 'جمعية قبضين', 800, 3, 1, 1733011200, 2400, 1733011200);",
            );
            rawDb.execute(
              "INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) "
              "VALUES (103, 240000, 'قبض جمعية جمعية قبضين', 1, 'income', 'text', 1733097600);",
            );
            rawDb.execute(
              "INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) "
              "VALUES (104, 240000, 'قبض جمعية جمعية قبضين', 1, 'income', 'text', 1733184000);",
            );

            // 4. Unpaid payout group: 0 matching income txs
            rawDb.execute(
              "INSERT INTO gamaeyas (id, name, monthly_amount, total_months, payout_turn, start_date, payout_amount, created_at) "
              "VALUES (5, 'جمعية لسه', 1000, 6, 3, 1733011200, 6000, 1733011200);",
            );
            rawDb.execute(
              "INSERT INTO gamaeya_payments (id, gamaeya_id, month_number, paid_at) "
              "VALUES (1, 5, 1, 1733011200);",
            );

            rawDb.execute('PRAGMA user_version = 11;');
          },
        ),
      );

      final cols = await db
          .customSelect("PRAGMA table_info('gamaeyas');")
          .get();
      final colNames = cols.map((r) => r.read<String>('name')).toSet();
      expect(colNames, containsAll(['payout_transaction_id', 'cancelled_at']));

      final gamaeyas = await (db.select(db.gamaeyas)
            ..orderBy([(g) => OrderingTerm.asc(g.id)]))
          .get();
      expect(gamaeyas.length, equals(5));

      // Group 1 backfilled to 101
      expect(gamaeyas[0].id, equals(1));
      expect(gamaeyas[0].payoutTransactionId, equals(101));
      expect(gamaeyas[0].cancelledAt, isNull);

      // Groups 2, 3, 4, 5 left null
      expect(gamaeyas[1].payoutTransactionId, isNull);
      expect(gamaeyas[2].payoutTransactionId, isNull);
      expect(gamaeyas[3].payoutTransactionId, isNull);
      expect(gamaeyas[4].payoutTransactionId, isNull);

      // Existing payments and transactions preserved intact
      expect((await db.select(db.transactions).get()).length, equals(4));
      expect((await db.select(db.gamaeyaPayments).get()).length, equals(1));

      await db.close();
    });

    test('7. Backup roundtrip preserves payout_transaction_id & cancelled_at, restores v11 snapshot, rejects newer schema', () async {
      final remote = _InMemoryBackupRemoteDataSource();
      final repo = BackupRepositoryImpl(remote);
      final sourceDb = AppDatabase(NativeDatabase.memory());

      final cat = await (sourceDb.select(sourceDb.categories)
            ..where((c) => c.name.equals('أكل')))
          .getSingle();

      final payoutTxId = await sourceDb.into(sourceDb.transactions).insert(
            TransactionsCompanion.insert(
              amount: 600000,
              description: 'قبض جمعية جمعية الوفا',
              categoryId: cat.id,
              kind: 'income',
              source: 'text',
              createdAt: DateTime.utc(2026, 12, 10),
            ),
          );

      final cancelledAt = DateTime.utc(2026, 12, 15, 9, 30);
      final gId = await sourceDb.into(sourceDb.gamaeyas).insert(
            GamaeyasCompanion.insert(
              name: 'جمعية الوفا',
              monthlyAmount: 1000.0,
              totalMonths: 6,
              payoutTurn: 2,
              startDate: DateTime.utc(2026, 11, 1),
              payoutAmount: 6000.0,
              payoutTransactionId: Value(payoutTxId),
              cancelledAt: Value(cancelledAt),
            ),
          );

      await repo.uploadBackup(uid: 'u_v12', db: sourceDb);

      final targetDb = AppDatabase(NativeDatabase.memory());
      await repo.restoreBackup(uid: 'u_v12', db: targetDb);

      final restored = await targetDb.select(targetDb.gamaeyas).get();
      expect(restored.length, equals(1));
      expect(restored.first.id, equals(gId));
      expect(restored.first.payoutTransactionId, equals(payoutTxId));
      expect(restored.first.cancelledAt?.toUtc(), equals(cancelledAt));

      // Older v11 snapshot (missing payout_transaction_id & cancelled_at) restores cleanly
      final oldV11Snapshot = BackupSnapshot(
        schemaVersion: 11,
        createdAt: DateTime.utc(2026, 12, 1),
        tables: {
          'categories': [
            {
              'id': 1,
              'name': 'أكل',
              'icon': 'food',
              'color': '#4E8B7A',
              'is_default': 1,
              'is_archived': 0,
              'sort_order': 1,
              'created_by_ai': 0,
              'created_at': 1716000000,
            },
          ],
          'gamaeyas': [
            {
              'id': 10,
              'name': 'جمعية قديمة',
              'monthly_amount': 500.0,
              'total_months': 4,
              'payout_turn': 2,
              'start_date': 1733011200,
              'payout_amount': 2000.0,
              'created_at': 1733011200,
            },
          ],
        },
      );
      await repo.restoreFromSnapshot(snapshot: oldV11Snapshot, db: targetDb);
      final restoredOld = await targetDb.select(targetDb.gamaeyas).get();
      expect(restoredOld.length, equals(1));
      expect(restoredOld.first.name, equals('جمعية قديمة'));
      expect(restoredOld.first.payoutTransactionId, isNull);
      expect(restoredOld.first.cancelledAt, isNull);

      // Newer schema version is still rejected
      final newerSnapshot = BackupSnapshot(
        schemaVersion: targetDb.schemaVersion + 1,
        createdAt: DateTime.utc(2027, 1, 1),
        tables: const {},
      );
      await expectLater(
        () => repo.restoreFromSnapshot(snapshot: newerSnapshot, db: targetDb),
        throwsA(isA<NewerSchemaVersionException>()),
      );

      await sourceDb.close();
      await targetDb.close();
    });

    test('8. Migration from v5 database without transactions table completes without error and keeps all rows', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('PRAGMA user_version = 5;');
            rawDb.execute('''
              CREATE TABLE categories (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                icon TEXT NOT NULL,
                color TEXT NOT NULL,
                is_default INTEGER NOT NULL DEFAULT 0,
                is_archived INTEGER NOT NULL DEFAULT 0,
                sort_order INTEGER NOT NULL DEFAULT 0,
                created_by_ai INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL DEFAULT 0
              );
            ''');
            rawDb.execute('''
              CREATE TABLE goals (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                target_amount INTEGER NOT NULL,
                monthly_saving INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              );
            ''');
            rawDb.execute('''
              CREATE TABLE goal_savings (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                goal_id INTEGER NOT NULL REFERENCES goals (id),
                amount INTEGER NOT NULL,
                saved_at INTEGER NOT NULL
              );
            ''');
            rawDb.execute('''
              INSERT INTO goals (id, name, target_amount, monthly_saving, created_at) VALUES
              (1, 'لابتوب', 2000000, 200000, 1730900000);
            ''');
            rawDb.execute('''
              INSERT INTO goal_savings (id, goal_id, amount, saved_at) VALUES
              (1, 1, 500000, 1730900100);
            ''');
          },
        ),
      );
      addTearDown(db.close);

      final goals = await db.select(db.goals).get();
      final savings = await db.select(db.goalSavings).get();
      expect(goals.length, equals(1));
      expect(goals.first.name, equals('لابتوب'));
      expect(goals.first.icon, isNull);
      expect(savings.length, equals(1));
      expect(savings.first.amount, equals(500000));
    });

    test('9. Migration from v13 to v14 creates gamaeya_refunds table and preserves old cancelled gamaeya without refunds', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('PRAGMA user_version = 13;');
            rawDb.execute('''
              CREATE TABLE categories (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                icon TEXT NOT NULL,
                color TEXT NOT NULL,
                is_default INTEGER NOT NULL DEFAULT 0,
                is_archived INTEGER NOT NULL DEFAULT 0,
                sort_order INTEGER NOT NULL DEFAULT 0,
                created_by_ai INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL DEFAULT 0
              );
            ''');
            rawDb.execute('''
              CREATE TABLE transactions (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                amount INTEGER NOT NULL,
                description TEXT NOT NULL,
                category_id INTEGER NOT NULL REFERENCES categories (id),
                kind TEXT NOT NULL,
                source TEXT NOT NULL,
                note TEXT,
                foreign_amount REAL,
                foreign_currency TEXT,
                created_at INTEGER NOT NULL
              );
            ''');
            rawDb.execute('''
              CREATE TABLE gamaeyas (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                monthly_amount REAL NOT NULL,
                total_months INTEGER NOT NULL,
                payout_turn INTEGER NOT NULL,
                start_date INTEGER NOT NULL,
                payout_amount REAL NOT NULL,
                payout_transaction_id INTEGER REFERENCES transactions (id),
                cancelled_at INTEGER,
                created_at INTEGER NOT NULL
              );
            ''');
            rawDb.execute('''
              CREATE TABLE gamaeya_payments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                gamaeya_id INTEGER NOT NULL REFERENCES gamaeyas (id),
                month_number INTEGER NOT NULL,
                transaction_id INTEGER REFERENCES transactions (id),
                paid_at INTEGER NOT NULL,
                UNIQUE (gamaeya_id, month_number)
              );
            ''');
            rawDb.execute('''
              INSERT INTO categories (id, name, icon, color, is_default, sort_order, created_at)
              VALUES (24, 'جمعيات', 'gamaeya', '#2A9D8F', 1, 24, 1730900000);
            ''');
            rawDb.execute('''
              INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at)
              VALUES (10, 100000, 'قسط جمعية قديمة – شهر 1 من 5', 24, 'expense', 'text', 1730900100);
            ''');
            rawDb.execute('''
              INSERT INTO gamaeyas (id, name, monthly_amount, total_months, payout_turn, start_date, payout_amount, cancelled_at, created_at)
              VALUES (1, 'جمعية قديمة', 1000.0, 5, 3, 1730419200, 5000.0, 1730900200, 1730900000);
            ''');
            rawDb.execute('''
              INSERT INTO gamaeya_payments (id, gamaeya_id, month_number, transaction_id, paid_at)
              VALUES (1, 1, 1, 10, 1730900100);
            ''');
          },
        ),
      );
      addTearDown(db.close);

      final tableCheck = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='gamaeya_refunds';",
      ).get();
      expect(tableCheck, isNotEmpty);

      final gamaeyas = await db.select(db.gamaeyas).get();
      expect(gamaeyas.length, equals(1));
      expect(gamaeyas.first.name, equals('جمعية قديمة'));
      expect(gamaeyas.first.cancelledAt, isNotNull);

      final refunds = await db.select(db.gamaeyaRefunds).get();
      expect(refunds, isEmpty);
    });

    test('10. Backup then restore preserves gamaeya_refunds, and old v13 backup without gamaeya_refunds restores cleanly', () async {
      final remote = _InMemoryBackupRemoteDataSource();
      final backupRepo = BackupRepositoryImpl(remote);

      final sourceDb = AppDatabase(NativeDatabase.memory());
      addTearDown(sourceDb.close);

      final catId = await sourceDb.into(sourceDb.categories).insert(
            CategoriesCompanion.insert(
              name: 'دخل',
              icon: 'income',
              colorHex: '#4E8B7A',
            ),
          );
      final refundTxId = await sourceDb.into(sourceDb.transactions).insert(
            TransactionsCompanion.insert(
              amount: 50000,
              description: 'استرجاع جمعية البيت',
              categoryId: catId,
              kind: 'income',
              source: 'text',
              createdAt: DateTime.utc(2026, 12, 10),
            ),
          );
      final gId = await sourceDb.into(sourceDb.gamaeyas).insert(
            GamaeyasCompanion.insert(
              name: 'البيت',
              monthlyAmount: 1000.0,
              totalMonths: 4,
              payoutTurn: 2,
              startDate: DateTime.utc(2026, 12, 1),
              payoutAmount: 4000.0,
              cancelledAt: Value(DateTime.utc(2026, 12, 10)),
            ),
          );
      await sourceDb.into(sourceDb.gamaeyaRefunds).insert(
            GamaeyaRefundsCompanion.insert(
              gamaeyaId: gId,
              amount: 50000,
              transactionId: Value(refundTxId),
              refundedAt: DateTime.utc(2026, 12, 10),
            ),
          );

      await backupRepo.uploadBackup(uid: 'user_v14', db: sourceDb);

      final targetDb = AppDatabase(NativeDatabase.memory());
      addTearDown(targetDb.close);
      await backupRepo.restoreBackup(uid: 'user_v14', db: targetDb);

      final restoredRefunds = await targetDb.select(targetDb.gamaeyaRefunds).get();
      expect(restoredRefunds.length, equals(1));
      expect(restoredRefunds.first.gamaeyaId, equals(gId));
      expect(restoredRefunds.first.amount, equals(50000));
      expect(restoredRefunds.first.transactionId, equals(refundTxId));

      // Now restore an old v13 backup (without gamaeya_refunds key)
      final oldV13Snapshot = BackupSnapshot(
        schemaVersion: 13,
        createdAt: DateTime.utc(2026, 12, 1),
        tables: {
          'categories': [
            {
              'id': 1,
              'name': 'أكل',
              'icon': 'food',
              'color': '#4E8B7A',
              'is_default': 1,
              'is_archived': 0,
              'sort_order': 1,
              'created_by_ai': 0,
              'created_at': 1716000000,
            },
          ],
          'gamaeyas': [
            {
              'id': 2,
              'name': 'جمعية ١٣',
              'monthly_amount': 500.0,
              'total_months': 3,
              'payout_turn': 2,
              'start_date': 1730419200,
              'payout_amount': 1500.0,
              'payout_transaction_id': null,
              'cancelled_at': 1730900000,
              'created_at': 1730419200,
            },
          ],
        },
      );
      final processed = isolateCompressAndChunk(oldV13Snapshot.toJson());
      await remote.uploadBackup(
        uid: 'user_v13',
        meta: BackupMeta(
          schemaVersion: 13,
          chunkCount: processed.chunks.length,
          updatedAt: DateTime.utc(2026, 12, 1),
          tableCounts: processed.tableCounts,
          contentHash: processed.contentHash,
        ),
        chunks: processed.chunks,
      );
      await backupRepo.restoreBackup(uid: 'user_v13', db: targetDb);

      expect((await targetDb.select(targetDb.gamaeyas).get()).length, equals(1));
      expect(await targetDb.select(targetDb.gamaeyaRefunds).get(), isEmpty);
    });
  });
}
