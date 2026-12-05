import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import 'connection/db_connection.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Categories,
  Transactions,
  UserRules,
  MonthBudgets,
  Goals,
  GoalSavings,
  Reminders,
  Debts,
  DebtPayments,
  ExpectedIncomePlans,
  ExpectedIncomeReceipts,
  ExpectedIncomeReceiptParts,
  Gamaeyas,
  GamaeyaPayments,
  GamaeyaRefunds,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? openEncryptedConnection());

  @override
  int get schemaVersion => 14;

  static const List<({String name, String icon, String color, int sortOrder})>
      defaultCategoryDefinitions = [
    (name: 'أكل', icon: 'food', color: '#4E8B7A', sortOrder: 1),
    (name: 'مشروبات وكافيهات', icon: 'coffee', color: '#5C9A86', sortOrder: 2),
    (name: 'سوبر ماركت', icon: 'local_grocery_store', color: '#3A9D78', sortOrder: 3),
    (name: 'مواصلات', icon: 'transport', color: '#E8A83A', sortOrder: 4),
    (name: 'سيارة', icon: 'car', color: '#D9982E', sortOrder: 5),
    (name: 'ملابس', icon: 'clothes', color: '#7C6FA8', sortOrder: 6),
    (name: 'إلكترونيات', icon: 'phone', color: '#4A789C', sortOrder: 7),
    (name: 'بيت وأثاث', icon: 'home', color: '#8FA3BD', sortOrder: 8),
    (name: 'إيجار', icon: 'rent', color: '#6888A8', sortOrder: 9),
    (name: 'فواتير واتصالات', icon: 'bills', color: '#7E98A8', sortOrder: 10),
    (name: 'اشتراكات', icon: 'subscriptions', color: '#8B7DB8', sortOrder: 11),
    (name: 'صحة', icon: 'medical', color: '#3B8B88', sortOrder: 12),
    (name: 'عناية شخصية', icon: 'personal_care', color: '#D6A19A', sortOrder: 13),
    (name: 'تعليم', icon: 'education', color: '#5B9382', sortOrder: 14),
    (name: 'ترفيه', icon: 'entertainment', color: '#5BA3B8', sortOrder: 15),
    (name: 'سفر', icon: 'travel', color: '#4599A0', sortOrder: 16),
    (name: 'أطفال', icon: 'kids', color: '#E2976C', sortOrder: 17),
    (name: 'حيوانات أليفة', icon: 'pets', color: '#9E8268', sortOrder: 18),
    (name: 'هدايا ومناسبات', icon: 'gift', color: '#D47E8A', sortOrder: 19),
    (name: 'صدقات', icon: 'charity', color: '#C88B82', sortOrder: 20),
    (name: 'استثمار وادخار', icon: 'investment', color: '#3D7A68', sortOrder: 21),
    (name: 'ديون وأقساط', icon: 'debts', color: '#C0644B', sortOrder: 22),
    (name: 'أخرى', icon: 'other', color: '#9A9488', sortOrder: 23),
    (name: 'جمعيات', icon: 'gamaeya', color: '#2A9D8F', sortOrder: 24),
  ];

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        final sw = Stopwatch()..start();
        if (kDebugMode) {
          debugPrint('[DB_DEBUG] onCreate: creating all tables...');
        }
        try {
          await m.createAll();
        } catch (e) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] m.createAll failed: $e. Falling back to idempotent creation.');
          }
          for (final table in allTables) {
            try {
              final exists = (await customSelect(
                "SELECT 1 FROM sqlite_master WHERE type='table' AND name='${table.actualTableName}';",
              ).get()).isNotEmpty;
              if (!exists) {
                await m.createTable(table);
              }
            } catch (_) {}
          }
          final indices = [
            'CREATE INDEX IF NOT EXISTS idx_transactions_created_at ON transactions (created_at);',
            'CREATE INDEX IF NOT EXISTS idx_transactions_category_created ON transactions (category_id, created_at);',
            'CREATE INDEX IF NOT EXISTS idx_transactions_kind_created ON transactions (kind, created_at);',
            'CREATE INDEX IF NOT EXISTS idx_goal_savings_goal_id ON goal_savings (goal_id);',
            'CREATE INDEX IF NOT EXISTS idx_goal_savings_saved_at ON goal_savings (saved_at);',
            'CREATE INDEX IF NOT EXISTS idx_expected_income_receipts_plan_id ON expected_income_receipts (plan_id);',
            'CREATE INDEX IF NOT EXISTS idx_expected_income_receipts_due_date ON expected_income_receipts (due_date);',
            'CREATE INDEX IF NOT EXISTS idx_expected_income_receipt_parts_receipt_id ON expected_income_receipt_parts (receipt_id);',
            'CREATE INDEX IF NOT EXISTS idx_gamaeya_refunds_gamaeya_id ON gamaeya_refunds (gamaeya_id);',
          ];
          for (final sql in indices) {
            try {
              await customStatement(sql);
            } catch (_) {}
          }
        }
        await customStatement('PRAGMA user_version = $schemaVersion;');
        if (kDebugMode) {
          debugPrint('[DB_DEBUG] onCreate: tables verified/created in ${sw.elapsedMilliseconds}ms. Seeding 22 default categories if needed...');
        }

        // Seed 22 default categories once (idempotent)
        final catRows = await customSelect('SELECT count(*) as c FROM categories;').get();
        final catCount = catRows.isNotEmpty ? (catRows.first.data['c'] as num? ?? 0) : 0;
        if (catCount == 0) {
          final now = DateTime.now();
          await batch((b) {
            b.insertAll(
              categories,
              defaultCategoryDefinitions.map((def) {
                return CategoriesCompanion.insert(
                  name: def.name,
                  icon: def.icon,
                  colorHex: def.color,
                  isDefault: const Value(true),
                  sortOrder: Value(def.sortOrder),
                  createdAt: Value(now),
                );
              }).toList(),
            );
          });
        }
        if (kDebugMode) {
          debugPrint('[DB_DEBUG] onCreate: seeded 22 default categories in ${sw.elapsedMilliseconds}ms total');
        }
      },
      onUpgrade: (Migrator m, int from, int to) async {
        final sw = Stopwatch()..start();
        if (kDebugMode) {
          debugPrint('[DB_DEBUG] onUpgrade: starting migration from version $from to $to...');
        }

        Future<Set<String>> getColumns(String tableName) async {
          final rows = await customSelect("PRAGMA table_info('$tableName');").get();
          return rows.map((r) => r.read<String>('name')).toSet();
        }

        Future<bool> tableExists(String tableName) async {
          final rows = await customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='$tableName';",
          ).get();
          return rows.isNotEmpty;
        }

        if (from < 2) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v1->v2): checking note column in transactions');
          }
          final txCols = await getColumns('transactions');
          if (!txCols.contains('note')) {
            await m.addColumn(transactions, transactions.note);
            if (kDebugMode) {
              debugPrint('[DB_DEBUG] onUpgrade (v1->v2): added note column');
            }
          }
        }

        if (from < 3) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v2->v3): checking new columns in categories');
          }
          // 1. Add new columns to categories if not already present
          final catCols = await getColumns('categories');
          if (!catCols.contains('is_archived')) {
            await m.addColumn(categories, categories.isArchived);
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: added is_archived column');
          }
          if (!catCols.contains('sort_order')) {
            await m.addColumn(categories, categories.sortOrder);
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: added sort_order column');
          }
          if (!catCols.contains('created_by_ai')) {
            await m.addColumn(categories, categories.createdByAi);
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: added created_by_ai column');
          }
          if (!catCols.contains('created_at')) {
            // SQLite accepts constant defaults like 0 in ALTER TABLE ADD COLUMN.
            await customStatement(
              'ALTER TABLE categories ADD COLUMN created_at INTEGER NOT NULL DEFAULT 0;',
            );
            final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
            await customStatement(
              'UPDATE categories SET created_at = $nowSec WHERE created_at = 0 OR created_at IS NULL;',
            );
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: added and backfilled created_at column');
          }

          // Ensure any row with created_at = 0 or NULL is updated
          final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
          await customStatement(
            'UPDATE categories SET created_at = $nowSec WHERE created_at = 0 OR created_at IS NULL;',
          );

          // 2. Add foreign amount and currency to transactions if not already present
          final txCols = await getColumns('transactions');
          if (!txCols.contains('foreign_amount')) {
            await m.addColumn(transactions, transactions.foreignAmount);
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: added foreign_amount column');
          }
          if (!txCols.contains('foreign_currency')) {
            await m.addColumn(transactions, transactions.foreignCurrency);
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: added foreign_currency column');
          }

          // 3. Create user_rules table if not exists
          final userRulesTable = await customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='user_rules';",
          ).get();
          if (userRulesTable.isEmpty) {
            await m.createTable(userRules);
            if (kDebugMode) debugPrint('[DB_DEBUG] onUpgrade: created user_rules table');
          }

          // 4. Migration of old categories:
          // Update 'قهوة وكافيهات' -> 'مشروبات'
          await customStatement(
            "UPDATE categories SET name = 'مشروبات', icon = 'coffee' WHERE name = 'قهوة وكافيهات';",
          );

          // Update 'ديون' -> 'ديون وأقساط'
          await customStatement(
            "UPDATE categories SET name = 'ديون وأقساط', icon = 'debts' WHERE name = 'ديون';",
          );

          // Seed any missing default categories from the 22 defaults (idempotent)
          final existingRows = await customSelect('SELECT name FROM categories;').get();
          final existingNames = existingRows.map((c) => c.read<String>('name').trim()).toSet();
          final now = DateTime.now();

          int newlySeededCount = 0;
          for (final def in defaultCategoryDefinitions) {
            if (!existingNames.contains(def.name)) {
              await into(categories).insert(
                CategoriesCompanion.insert(
                  name: def.name,
                  icon: def.icon,
                  colorHex: def.color,
                  isDefault: const Value(true),
                  sortOrder: Value(def.sortOrder),
                  createdAt: Value(now),
                ),
              );
              newlySeededCount++;
            }
          }
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade: seeded $newlySeededCount missing default categories');
          }
        }

        if (from < 4) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v3->v4): updating category names to standard and seeding سوبر ماركت');
          }
          await customStatement(
            "UPDATE categories SET name = 'مشروبات وكافيهات', icon = 'coffee' WHERE name = 'مشروبات' OR name = 'قهوة وكافيهات';",
          );
          await customStatement(
            "UPDATE categories SET name = 'فواتير واتصالات', icon = 'bills' WHERE name = 'فواتير';",
          );
          await customStatement(
            "UPDATE categories SET name = 'سفر', icon = 'travel' WHERE name = 'سفر وسياحة';",
          );
          await customStatement(
            "UPDATE categories SET icon = 'gamaeya' WHERE name = 'جمعيات' AND icon = 'savings';",
          );

          final existingRows = await customSelect('SELECT name FROM categories;').get();
          final existingNames = existingRows.map((c) => c.read<String>('name').trim()).toSet();
          final now = DateTime.now();

          for (final def in defaultCategoryDefinitions) {
            if (!existingNames.contains(def.name)) {
              await into(categories).insert(
                CategoriesCompanion.insert(
                  name: def.name,
                  icon: def.icon,
                  colorHex: def.color,
                  isDefault: const Value(true),
                  sortOrder: Value(def.sortOrder),
                  createdAt: Value(now),
                ),
              );
            }
          }
        }

        if (from < 5) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v4->v5): checking goal_savings table');
          }
          if (!await tableExists('goal_savings')) {
            await m.createTable(goalSavings);
          }
        }

        if (from < 6) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v5->v6): adding icon column to goals');
          }
          if (await tableExists('goals')) {
            final goalCols = await getColumns('goals');
            if (!goalCols.contains('icon')) {
              await m.addColumn(goals, goals.icon);
            }
          } else {
            await m.createTable(goals);
          }
        }

        if (from < 7) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v6->v7): adding transaction_id column to debt_payments');
          }
          if (await tableExists('debt_payments')) {
            final dpCols = await getColumns('debt_payments');
            if (!dpCols.contains('transaction_id')) {
              await m.addColumn(debtPayments, debtPayments.transactionId);
            }
          } else {
            await m.createTable(debtPayments);
          }
          if (!await tableExists('debts')) {
            await m.createTable(debts);
          }
          final catRows = await customSelect("SELECT id FROM categories WHERE name = 'ديون';").get();
          if (catRows.isEmpty) {
            final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
            await customStatement(
              "INSERT INTO categories (name, icon, color, is_default, sort_order, created_by_ai, created_at) "
              "VALUES ('ديون', 'debts', '#C0644B', 1, 22, 0, $nowSec);",
            );
          }
        }

        if (from < 8) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v7->v8): adding lead_days column to debts');
          }
          if (await tableExists('debts')) {
            final debtCols = await getColumns('debts');
            if (!debtCols.contains('lead_days')) {
              await m.addColumn(debts, debts.leadDays);
            }
          }
        }

        if (from < 9) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v8->v9): adding updated_at column to debts');
          }
          if (await tableExists('debts')) {
            final debtCols = await getColumns('debts');
            if (!debtCols.contains('updated_at')) {
              await m.addColumn(debts, debts.updatedAt);
              await customStatement('UPDATE debts SET updated_at = created_at WHERE updated_at IS NULL;');
            }
          }
        }

        if (from < 10) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v9->v10): creating expected_income tables');
          }
          if (!await tableExists('expected_income_plans')) {
            await m.createTable(expectedIncomePlans);
          }
          if (!await tableExists('expected_income_receipts')) {
            await m.createTable(expectedIncomeReceipts);
          }
        }

        if (from < 11) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v10->v11): creating gamaeyas and gamaeya_payments tables');
          }
          if (!await tableExists('gamaeyas')) {
            await m.createTable(gamaeyas);
          }
          if (!await tableExists('gamaeya_payments')) {
            await m.createTable(gamaeyaPayments);
          }
        }

        if (from < 12) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v11->v12): adding payout_transaction_id and cancelled_at to gamaeyas');
          }
          if (await tableExists('gamaeyas')) {
            final gamaeyaCols = await getColumns('gamaeyas');
            if (!gamaeyaCols.contains('payout_transaction_id')) {
              await m.addColumn(gamaeyas, gamaeyas.payoutTransactionId);
            }
            if (!gamaeyaCols.contains('cancelled_at')) {
              await m.addColumn(gamaeyas, gamaeyas.cancelledAt);
            }

            if (await tableExists('transactions')) {
              final updatedGamaeyaCols = await getColumns('gamaeyas');
              if (updatedGamaeyaCols.contains('payout_transaction_id') &&
                  updatedGamaeyaCols.contains('cancelled_at')) {
                await customStatement('''
                  UPDATE gamaeyas
                  SET payout_transaction_id = (
                    SELECT t.id
                    FROM transactions t
                    WHERE t.kind = 'income'
                      AND t.description = ('قبض جمعية ' || gamaeyas.name)
                    LIMIT 1
                  )
                  WHERE payout_transaction_id IS NULL
                    AND (
                      SELECT COUNT(*) FROM gamaeyas g2
                      WHERE g2.name = gamaeyas.name
                    ) = 1
                    AND (
                      SELECT COUNT(*) FROM transactions t
                      WHERE t.kind = 'income'
                        AND t.description = ('قبض جمعية ' || gamaeyas.name)
                    ) = 1;
                ''');
              }
            }
          } else {
            await m.createTable(gamaeyas);
          }
        }

        if (from < 13) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v12->v13): adding next_due_date and expected_income_receipt_parts');
          }
          if (await tableExists('expected_income_receipts')) {
            final receiptCols = await getColumns('expected_income_receipts');
            if (!receiptCols.contains('next_due_date')) {
              await m.addColumn(
                expectedIncomeReceipts,
                expectedIncomeReceipts.nextDueDate,
              );
            }
          } else {
            await m.createTable(expectedIncomeReceipts);
          }

          if (!await tableExists('expected_income_receipt_parts')) {
            await m.createTable(expectedIncomeReceiptParts);
          }

          try {
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_expected_income_receipt_parts_receipt_id ON expected_income_receipt_parts (receipt_id);',
            );
          } catch (_) {}

          if (await tableExists('expected_income_receipts') &&
              await tableExists('expected_income_receipt_parts')) {
            await customStatement('''
              INSERT INTO expected_income_receipt_parts (receipt_id, amount, received_at, transaction_id)
              SELECT r.id, r.received_amount, COALESCE(r.received_at, r.due_date), r.transaction_id
              FROM expected_income_receipts r
              WHERE r.status = 'received'
                AND r.received_amount IS NOT NULL
                AND NOT EXISTS (
                  SELECT 1 FROM expected_income_receipt_parts p
                  WHERE p.receipt_id = r.id
                );
            ''');
          }
        }

        if (from < 14) {
          if (kDebugMode) {
            debugPrint('[DB_DEBUG] onUpgrade (v13->v14): creating gamaeya_refunds table');
          }
          if (!await tableExists('gamaeya_refunds')) {
            await m.createTable(gamaeyaRefunds);
          }
          try {
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_gamaeya_refunds_gamaeya_id ON gamaeya_refunds (gamaeya_id);',
            );
          } catch (_) {}
        }

        if (kDebugMode) {
          debugPrint('[DB_DEBUG] onUpgrade: finished migration successfully in ${sw.elapsedMilliseconds}ms');
        }
      },
      beforeOpen: (details) async {
        final sw = Stopwatch()..start();
        if (kDebugMode) {
          debugPrint('[DB_DEBUG] beforeOpen: wasCreated=${details.wasCreated}, hadUpgrade=${details.hadUpgrade}, versionBefore=${details.versionBefore}, versionNow=${details.versionNow}');
        }
        await customStatement('PRAGMA foreign_keys = ON;');
        await customStatement('PRAGMA user_version = $schemaVersion;');
        // Ensure standard names and missing default categories (e.g. سوبر ماركت) are seeded idempotently
        try {
          await customStatement(
            "UPDATE categories SET name = 'مشروبات وكافيهات', icon = 'coffee' WHERE name = 'مشروبات' OR name = 'قهوة وكافيهات';",
          );
          await customStatement(
            "UPDATE categories SET name = 'فواتير واتصالات', icon = 'bills' WHERE name = 'فواتير';",
          );
          await customStatement(
            "UPDATE categories SET name = 'سفر', icon = 'travel' WHERE name = 'سفر وسياحة';",
          );
          await customStatement(
            "UPDATE categories SET icon = 'gamaeya' WHERE name = 'جمعيات' AND icon = 'savings';",
          );

          final existingRows = await customSelect('SELECT name FROM categories;').get();
          final existingNames = existingRows.map((c) => c.read<String>('name').trim()).toSet();
          final now = DateTime.now();

          for (final def in defaultCategoryDefinitions) {
            if (!existingNames.contains(def.name)) {
              await into(categories).insert(
                CategoriesCompanion.insert(
                  name: def.name,
                  icon: def.icon,
                  colorHex: def.color,
                  isDefault: const Value(true),
                  sortOrder: Value(def.sortOrder),
                  createdAt: Value(now),
                ),
              );
            }
          }
        } catch (_) {}
        if (kDebugMode) {
          debugPrint('[DB_DEBUG] beforeOpen: completed in ${sw.elapsedMilliseconds}ms');
        }
      },
    );
  }

  /// Clears all user transactions, budgets, debts, goals and custom categories,
  /// preserving only the default seeded categories.
  /// Child tables referencing parent tables via foreign keys are deleted first.
  Future<void> clearAllData() async {
    await transaction(() async {
      await delete(gamaeyaRefunds).go();
      await delete(gamaeyaPayments).go();
      await delete(gamaeyas).go();
      await delete(expectedIncomeReceiptParts).go();
      await delete(expectedIncomeReceipts).go();
      await delete(expectedIncomePlans).go();
      await delete(debtPayments).go();
      await delete(debts).go();
      await delete(goalSavings).go();
      await delete(goals).go();
      await delete(transactions).go();
      await delete(userRules).go();
      await delete(monthBudgets).go();
      await delete(reminders).go();
      await (delete(categories)..where((c) => c.isDefault.equals(false))).go();
    });
  }
}
