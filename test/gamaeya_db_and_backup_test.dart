import 'dart:typed_data';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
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
      expect(gamaeyat.first.icon, equals('savings'));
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
  });
}
