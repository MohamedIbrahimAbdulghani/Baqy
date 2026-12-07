// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/domain/models/backup_snapshot.dart';
import 'package:baqy/features/debts/domain/models/debt_item.dart';
import 'package:baqy/features/expected_income/data/repositories/expected_income_repository_impl.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_frequency.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_plan.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_receipt.dart';
import 'package:baqy/features/expected_income/domain/utils/expected_income_calculator.dart';
import 'package:baqy/features/expected_income/presentation/providers/expected_income_providers.dart';
import 'package:baqy/features/expected_income/presentation/screens/add_expected_income_screen.dart';
import 'package:baqy/features/expected_income/presentation/screens/expected_income_parts_screen.dart';
import 'package:baqy/features/expected_income/presentation/widgets/expected_income_view.dart';
import 'package:baqy/features/expected_income/presentation/widgets/receive_expected_income_sheet.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/reminders/domain/models/reminder_item.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  int rescheduleExpectedIncomeCalls = 0;
  final List<(int, DateTime)> scheduledReminders = [];
  final List<int> cancelledPlanIds = [];

  @override
  Future<void> rescheduleExpectedIncomes(
    List<ExpectedIncomePlan> plans,
    List<ExpectedIncomeReceipt> receipts,
  ) async {
    rescheduleExpectedIncomeCalls++;
    scheduledReminders.clear();
    final receiptsByPlan = <int, List<ExpectedIncomeReceipt>>{};
    for (final r in receipts) {
      receiptsByPlan.putIfAbsent(r.planId, () => []).add(r);
    }
    for (final plan in plans) {
      if (plan.isDeleted) {
        cancelledPlanIds.add(NotificationService.expectedIncomeNotificationId(plan.id));
        continue;
      }
      final sched = ExpectedIncomeCalculator.calculateNotificationSchedule(
        plan: plan,
        planReceipts: receiptsByPlan[plan.id] ?? const [],
        now: DateTime.utc(2026, 6, 15, 8, 0),
      );
      if (sched != null) {
        scheduledReminders.add((
          NotificationService.expectedIncomeNotificationId(plan.id),
          sched.notificationMoment,
        ));
      } else {
        cancelledPlanIds.add(NotificationService.expectedIncomeNotificationId(plan.id));
      }
    }
  }

  @override
  Future<void> cancelExpectedIncomeNotification(int planId) async {
    cancelledPlanIds.add(NotificationService.expectedIncomeNotificationId(planId));
  }

  @override
  Future<void> rescheduleReminders(List<ReminderItem> reminders) async {}

  @override
  Future<void> rescheduleDebts(List<DebtItem> debts) async {}
}

class _FakeBackupRemoteDataSource implements BackupRemoteDataSource {
  BackupMeta? storedMeta;
  final Map<int, Uint8List> storedChunks = {};
  final _metaController = StreamController<BackupMeta?>.broadcast();

  @override
  Future<BackupMeta?> getMeta(String uid) async => storedMeta;

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async =>
      [for (var i = 0; i < chunkCount; i++) storedChunks[i]!];

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {
    storedMeta = meta;
    storedChunks.clear();
    for (var i = 0; i < chunks.length; i++) {
      storedChunks[i] = chunks[i];
    }
    _metaController.add(meta);
  }

  @override
  Stream<BackupMeta?> watchMeta(String uid) => _metaController.stream;

  @override
  Future<void> deleteBackupStrict(String uid) => deleteBackup(uid);

  @override
  Future<void> deleteBackup(String uid) async {}

  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
  });

  group('Partial Receipts - Repository, Validation, Balance & Notifications', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpectedIncomeRepositoryImpl expectedRepo;
    late ExpenseRepositoryImpl expenseRepo;
    final fixedNow = DateTime.utc(2026, 12, 15, 10, 0);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expectedRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => fixedNow,
      );
      expenseRepo = ExpenseRepositoryImpl(db);
      await expenseRepo.setMonthBudget(yearMonth: '2026-06', amount: 1000000);
      await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    test('one part then the remainder completes the occurrence and creates locked income rows', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000, // 14,000 EGP
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: true,
        reminderOffsetDays: 0,
      );

      final occDue = DateTime.utc(2026, 6, 15);
      final nextDue = DateTime.utc(2026, 12, 15);

      // Part 1: 7,000 EGP in June
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: occDue,
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: nextDue,
      );

      // Still incomplete -> recurring plan stays on 2026-06-15!
      var plans = await expectedRepo.getAllPlans();
      var receipts = await expectedRepo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.isPartial, isTrue);
      expect(receipts.first.parts.length, equals(1));
      expect(receipts.first.remainingForPlan(1400000), equals(700000));
      expect(
        ExpectedIncomeCalculator.calculateNextDueDate(
          plan: plans.first,
          planReceipts: receipts,
        ),
        equals(occDue),
      );

      // June balance increased by 7,000 EGP and transaction is locked expected_income
      final juneRem = await expenseRepo.getRemainingOfMonth('2026-06');
      expect(juneRem.income, equals(700000));
      expect(juneRem.remaining, equals(1700000));

      // Part 2: remaining 7,000 EGP in Dec
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: occDue,
        amount: 700000,
        receivedAt: DateTime.utc(2026, 12, 15, 9),
      );

      receipts = await expectedRepo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.isReceived, isTrue);
      expect(receipts.first.isCompleteForPlan(1400000), isTrue);
      expect(receipts.first.parts.length, equals(2));
      expect(receipts.first.totalReceivedAmount, equals(1400000));
      expect(receipts.first.nextDueDate, isNull);

      // Now recurring yearly plan advances to 2027-06-15!
      expect(
        ExpectedIncomeCalculator.calculateNextDueDate(
          plan: plans.first,
          planReceipts: receipts,
        ),
        equals(DateTime.utc(2027, 6, 15)),
      );

      // Dec balance increased by 7,000 EGP
      final decRem = await expenseRepo.getRemainingOfMonth('2026-12');
      expect(decRem.income, equals(700000));
      expect(decRem.remaining, equals(1700000));

      // 2 locked income transactions exist, refusing edit/delete
      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(2));
      for (final tx in txs) {
        expect(tx.kind, equals('income'));
        expect(tx.source, equals('expected_income'));
        expect(
          () => expenseRepo.deleteTransaction(tx.id),
          throwsUnsupportedError,
        );
      }
    });

    test('amount greater than remaining is rejected in repository (initial and after partial)', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final occDue = DateTime.utc(2026, 6, 15);

      // 15,000 > 14,000 rejected
      await expectLater(
        () => expectedRepo.confirmReceipt(
          planId: planId,
          dueDate: occDue,
          amount: 1500000,
          receivedAt: DateTime.utc(2026, 6, 15, 10),
        ),
        throwsArgumentError,
      );

      // Receive 7,000 -> remaining is 7,000
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: occDue,
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
      );

      // 8,000 > 7,000 remaining rejected
      await expectLater(
        () => expectedRepo.confirmReceipt(
          planId: planId,
          dueDate: occDue,
          amount: 800000,
          receivedAt: DateTime.utc(2026, 6, 16, 10),
        ),
        throwsArgumentError,
      );

      expect((await db.select(db.transactions).get()).length, equals(1));
    });

    test('amount zero or negative is rejected', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار',
        amount: 500000,
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      for (final bad in [0, -100, -500000]) {
        await expectLater(
          () => expectedRepo.confirmReceipt(
            planId: planId,
            dueDate: DateTime.utc(2026, 12, 1),
            amount: bad,
            receivedAt: DateTime.utc(2026, 12, 1, 10),
          ),
          throwsArgumentError,
        );
      }
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('two quick concurrent saves cannot exceed the remaining', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final occDue = DateTime.utc(2026, 6, 15);
      int successCount = 0;
      int errorCount = 0;

      await Future.wait([
        expectedRepo
            .confirmReceipt(
              planId: planId,
              dueDate: occDue,
              amount: 1000000, // 10,000
              receivedAt: DateTime.utc(2026, 6, 15, 10),
            )
            .then((_) => successCount++)
            .catchError((_) => errorCount++),
        expectedRepo
            .confirmReceipt(
              planId: planId,
              dueDate: occDue,
              amount: 1000000, // 10,000
              receivedAt: DateTime.utc(2026, 6, 15, 10),
            )
            .then((_) => successCount++)
            .catchError((_) => errorCount++),
      ]);

      expect(successCount, equals(1));
      expect(errorCount, equals(1));

      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      expect(txs.single.amount, equals(1000000));
    });

    test('remaining due date schedules reminder (300000+); "مش دلوقتي" schedules none', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      // Save with remaining due date -> schedules 300000 + planId
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );

      expect(
        fakeNotif.scheduledReminders.any(
          (e) =>
              e.$1 == NotificationService.expectedIncomeNotificationId(planId) &&
              e.$2 == DateTime(2026, 12, 15, 9, 0, 0),
        ),
        isTrue,
      );

      // Receive another part with "مش دلوقتي" (nextDueDate = null) -> cancels, schedules none
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 200000,
        receivedAt: DateTime.utc(2026, 7, 1, 10),
        nextDueDate: null,
      );

      expect(
        fakeNotif.scheduledReminders.where(
          (e) => e.$1 == NotificationService.expectedIncomeNotificationId(planId),
        ),
        isEmpty,
      );
      expect(
        fakeNotif.cancelledPlanIds,
        contains(NotificationService.expectedIncomeNotificationId(planId)),
      );
    });

    test('fully received in one go behaves as before and advances recurring plan', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 6, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 1),
        amount: 400000,
        receivedAt: DateTime.utc(2026, 6, 1, 12),
      );

      final receipts = await expectedRepo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.isReceived, isTrue);
      expect(receipts.first.parts.length, equals(1));

      final plan = (await expectedRepo.getPlanById(planId))!;
      expect(
        ExpectedIncomeCalculator.calculateNextDueDate(
          plan: plan,
          planReceipts: receipts,
        ),
        equals(DateTime.utc(2026, 7, 1)),
      );
    });

    test('year summary splits partial received and remaining across their months without duplicating', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );

      final summary = ExpectedIncomeCalculator.calculateYearSummary(
        year: 2026,
        plans: await expectedRepo.getAllPlans(),
        receipts: await expectedRepo.getAllReceipts(),
      );

      expect(summary.monthlyTotalsPiastres[5], equals(700000)); // June
      expect(summary.monthlyTotalsPiastres[11], equals(700000)); // Dec
      expect(summary.totalExpectedPiastres, equals(1400000));
      expect(summary.sourcesCount, equals(1));
    });
  });

  group('Migration v12 -> v13 & Backup/Restore', () {
    late Directory tempDir;
    late File dbFile;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('baqy_partial_mig_');
      dbFile = File('${tempDir.path}/v12.db');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('v12 -> v13 migration backfills old receipts as one full part and keeps old data unchanged', () async {
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      raw.execute('PRAGMA user_version = 12;');
      raw.execute('''
        CREATE TABLE categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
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
      raw.execute('''
        CREATE TABLE transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          amount INTEGER NOT NULL,
          description TEXT NOT NULL,
          category_id INTEGER NOT NULL REFERENCES categories(id),
          kind TEXT NOT NULL,
          source TEXT NOT NULL,
          note TEXT,
          foreign_amount REAL,
          foreign_currency TEXT,
          created_at INTEGER NOT NULL
        );
      ''');
      raw.execute('CREATE TABLE user_rules (id INTEGER PRIMARY KEY AUTOINCREMENT, keyword TEXT NOT NULL, category_id INTEGER NOT NULL REFERENCES categories(id), created_at INTEGER NOT NULL DEFAULT 0);');
      raw.execute('CREATE TABLE month_budgets (year_month TEXT PRIMARY KEY, amount INTEGER NOT NULL);');
      raw.execute('CREATE TABLE goals (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, target_amount INTEGER NOT NULL, monthly_saving INTEGER NOT NULL, created_at INTEGER NOT NULL, icon TEXT);');
      raw.execute('CREATE TABLE goal_savings (id INTEGER PRIMARY KEY AUTOINCREMENT, goal_id INTEGER NOT NULL REFERENCES goals(id), amount INTEGER NOT NULL, saved_at INTEGER NOT NULL);');
      raw.execute('CREATE TABLE reminders (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, amount INTEGER NOT NULL, due_date INTEGER NOT NULL, repeat TEXT NOT NULL, lead_days INTEGER NOT NULL);');
      raw.execute('CREATE TABLE debts (id INTEGER PRIMARY KEY AUTOINCREMENT, person_name TEXT NOT NULL, direction TEXT NOT NULL, total_amount INTEGER NOT NULL, due_date INTEGER, lead_days INTEGER NOT NULL DEFAULT 2, reminder_enabled INTEGER NOT NULL DEFAULT 0, archived INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER);');
      raw.execute('CREATE TABLE debt_payments (id INTEGER PRIMARY KEY AUTOINCREMENT, debt_id INTEGER NOT NULL REFERENCES debts(id), amount INTEGER NOT NULL, paid_at INTEGER NOT NULL, transaction_id INTEGER REFERENCES transactions(id));');
      raw.execute('''
        CREATE TABLE expected_income_plans (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          amount INTEGER NOT NULL,
          frequency TEXT NOT NULL,
          first_due_date INTEGER NOT NULL,
          reminder_enabled INTEGER NOT NULL DEFAULT 0,
          reminder_offset_days INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
      raw.execute('''
        CREATE TABLE expected_income_receipts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          plan_id INTEGER NOT NULL REFERENCES expected_income_plans(id),
          due_date INTEGER NOT NULL,
          status TEXT NOT NULL,
          received_amount INTEGER,
          received_at INTEGER,
          transaction_id INTEGER REFERENCES transactions(id)
        );
      ''');
      raw.execute('CREATE TABLE gamaeyas (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, monthly_amount REAL NOT NULL, total_months INTEGER NOT NULL, payout_turn INTEGER NOT NULL, start_date INTEGER NOT NULL, payout_amount REAL NOT NULL, payout_transaction_id INTEGER, cancelled_at INTEGER, created_at INTEGER NOT NULL DEFAULT 0);');
      raw.execute('CREATE TABLE gamaeya_payments (id INTEGER PRIMARY KEY AUTOINCREMENT, gamaeya_id INTEGER NOT NULL, month_number INTEGER NOT NULL, transaction_id INTEGER, paid_at INTEGER NOT NULL);');

      raw.execute("INSERT INTO categories (id, name, icon, color, is_default) VALUES (1, 'أكل', 'food', '#4E8B7A', 1);");
      raw.execute("INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) VALUES (10, 400000, 'إيجار الشقة', 1, 'income', 'expected_income', 1780272000);");
      raw.execute("INSERT INTO expected_income_plans (id, name, amount, frequency, first_due_date, created_at) VALUES (5, 'إيجار الشقة', 400000, 'monthly', 1780272000, 1767225600);");
      raw.execute("INSERT INTO expected_income_receipts (id, plan_id, due_date, status, received_amount, received_at, transaction_id) VALUES (7, 5, 1780272000, 'received', 400000, 1780272000, 10);");
      raw.close();

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      final repo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: _FakeNotificationService(),
      );

      final receipts = await repo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.id, equals(7));
      expect(receipts.first.status, equals('received'));
      expect(receipts.first.receivedAmount, equals(400000));
      expect(receipts.first.parts.length, equals(1));
      expect(receipts.first.parts.first.amount, equals(400000));
      expect(receipts.first.parts.first.transactionId, equals(10));
    });

    test('backup then restore keeps parts and restoring an old v12 backup works', () async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      final backupRepo = BackupRepositoryImpl(_FakeBackupRemoteDataSource());
      final expectedRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => DateTime.utc(2026, 6, 15, 10),
      );

      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );

      final snapshot = await backupRepo.exportSnapshot(db);
      expect(snapshot.schemaVersion, equals(db.schemaVersion));
      expect(snapshot.tables['expected_income_receipt_parts']!.length, equals(1));

      await db.clearAllData();
      expect(await expectedRepo.getAllReceipts(), isEmpty);

      await backupRepo.restoreFromSnapshot(snapshot: snapshot, db: db);
      final restored = await expectedRepo.getAllReceipts();
      expect(restored.length, equals(1));
      expect(restored.first.isPartial, isTrue);
      expect(restored.first.parts.length, equals(1));
      expect(restored.first.parts.first.amount, equals(700000));
      expect(restored.first.nextDueDate, isNotNull);

      // Now test restoring an OLD v12 snapshot without expected_income_receipt_parts
      final catRows = await db.select(db.categories).get();
      final v12Snapshot = BackupSnapshot(
        schemaVersion: 12,
        createdAt: DateTime.utc(2026, 6, 15),
        tables: {
          'categories': [
            for (final c in catRows)
              {
                'id': c.id,
                'name': c.name,
                'icon': c.icon,
                'color': c.colorHex,
                'is_default': c.isDefault ? 1 : 0,
                'is_archived': c.isArchived ? 1 : 0,
                'sort_order': c.sortOrder,
                'created_by_ai': c.createdByAi ? 1 : 0,
                'created_at': c.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
              }
          ],
          'transactions': [
            {
              'id': 1,
              'amount': 400000,
              'description': 'إيجار قديم',
              'category_id': 1,
              'kind': 'income',
              'source': 'expected_income',
              'created_at': 1780272000,
            },
          ],
          'expected_income_plans': [
            {
              'id': 1,
              'name': 'إيجار قديم',
              'amount': 400000,
              'frequency': 'monthly',
              'first_due_date': 1780272000,
              'reminder_enabled': 0,
              'reminder_offset_days': 0,
              'created_at': 1767225600,
            },
          ],
          'expected_income_receipts': [
            {
              'id': 1,
              'plan_id': 1,
              'due_date': 1780272000,
              'status': 'received',
              'received_amount': 400000,
              'received_at': 1780272000,
              'transaction_id': 1,
            },
          ],
        },
      );

      await backupRepo.restoreFromSnapshot(snapshot: v12Snapshot, db: db);
      final oldRestored = await expectedRepo.getAllReceipts();
      expect(oldRestored.length, equals(1));
      expect(oldRestored.first.isReceived, isTrue);
      expect(oldRestored.first.parts.length, equals(1));
      expect(oldRestored.first.parts.first.amount, equals(400000));
    });
  });

  group('Partial UI, Card, Parts Screen & Label Change Widget Tests', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpectedIncomeRepositoryImpl expectedRepo;
    late ExpenseRepositoryImpl expenseRepo;
    DateTime fixedClock() => DateTime.utc(2026, 6, 15, 10, 0);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expectedRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: fixedClock,
      );
      expenseRepo = ExpenseRepositoryImpl(db);
      await expenseRepo.setMonthBudget(yearMonth: '2026-06', amount: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    Widget wrapApp(ProviderContainer container, Widget child) {
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );
    }

    testWidgets('AddExpectedIncomeScreen shows "ميعاد الاستلام" label instead of "أول ميعاد"', (tester) async {
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(wrapApp(container, const AddExpectedIncomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('ميعاد الاستلام'), findsOneWidget);
      expect(find.text('أول ميعاد'), findsNothing);
    });

    testWidgets('ReceiveExpectedIncomeSheet pre-fills remaining, validates > remaining, and shows partial due date question', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final plan = (await expectedRepo.getPlanById(planId))!;
      final item = ExpectedIncomeCalculator.buildUpcomingList(
        plans: [plan],
        receipts: const [],
        now: fixedClock(),
      ).first;

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeClockProvider.overrideWithValue(fixedClock),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
          expenseRepositoryProvider.overrideWithValue(expenseRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        wrapApp(
          container,
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  ReceiveExpectedIncomeSheet.show(context: context, item: item);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Enter 15000 > 14000 -> shows validation error & blocks save
      await tester.enterText(find.byType(TextFormField), '15000');
      await tester.pumpAndSettle();
      expect(find.text('المبلغ أكبر من المتبقي (١٤,٠٠٠ جنيه)'), findsOneWidget);
      await tester.tap(find.text('تأكيد الاستلام'));
      await tester.pumpAndSettle();
      expect(await expectedRepo.getAllReceipts(), isEmpty);

      // Enter 7000 -> shows "الباقي ٧,٠٠٠ جنيه، هتستلمه إمتى؟" and "مش دلوقتي"
      await tester.enterText(find.byType(TextFormField), '7000');
      await tester.pumpAndSettle();
      expect(find.text('الباقي ٧,٠٠٠ جنيه، هتستلمه إمتى؟'), findsOneWidget);
      expect(find.text('مش دلوقتي'), findsOneWidget);

      await tester.tap(find.text('تأكيد الاستلام'));
      await tester.pumpAndSettle();

      final receipts = await expectedRepo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.isPartial, isTrue);
      expect(receipts.first.totalReceivedAmount, equals(700000));
    });

    testWidgets('Card shows progress bar & partial summary, tapping opens Parts screen, and completing shows "اكتمل"', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeClockProvider.overrideWithValue(fixedClock),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
          expenseRepositoryProvider.overrideWithValue(expenseRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        wrapApp(container, const Scaffold(body: ExpectedIncomeView())),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('الباقي ١٥ ديسمبر'), findsOneWidget);
      expect(find.textContaining('استلمت'), findsWidgets);

      // Tap the partial card -> opens ExpectedIncomePartsScreen
      await tester.tap(find.text('إيجار الأرض'));
      await tester.pumpAndSettle();

      expect(find.byType(ExpectedIncomePartsScreen), findsOneWidget);
      expect(find.text('الأجزاء'), findsOneWidget);
      expect(find.text('١٤,٠٠٠ جنيه'), findsOneWidget);
      expect(find.text('+٧,٠٠٠ جنيه'), findsOneWidget);
      expect(find.text('متبقي ٧,٠٠٠ جنيه'), findsOneWidget);
      expect(find.text('الميعاد ١٥ ديسمبر ٢٠٢٦'), findsOneWidget);

      // Complete the remainder via repository -> Parts screen updates to show "اكتمل"
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 11),
      );
      await tester.pumpAndSettle();

      expect(find.text('اكتمل'), findsOneWidget);
    });
  });

  group('Part B & Part C - Edit Lock, Delete Refusal, Close Partial & Reminder Fixes', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpectedIncomeRepositoryImpl expectedRepo;
    late ExpenseRepositoryImpl expenseRepo;
    DateTime fixedClock() => DateTime.utc(2026, 6, 15, 15, 0); // 18:00 Cairo (after 09:00)

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expectedRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: fixedClock,
      );
      expenseRepo = ExpenseRepositoryImpl(db);
      await expenseRepo.setMonthBudget(yearMonth: '2026-06', amount: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    Widget wrapApp(ProviderContainer container, Widget child) {
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );
    }

    test('editing amount is rejected after a part, while name and remaining due date can be edited', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: true,
        reminderOffsetDays: 1,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );

      // Attempt to change amount -> rejected
      await expectLater(
        () => expectedRepo.updatePlan(
          id: planId,
          name: 'إيجار الأرض',
          amount: 1600000,
          frequency: ExpectedIncomeFrequency.yearly,
          firstDueDate: DateTime(2026, 6, 15),
          reminderEnabled: true,
          reminderOffsetDays: 1,
        ),
        throwsArgumentError,
      );

      // Edit name and remaining due date (keeping same amount) -> succeeds and reschedules reminder
      await expectedRepo.updatePlan(
        id: planId,
        name: 'إيجار الأرض الجديد',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: true,
        reminderOffsetDays: 1,
        partialNextDueDate: DateTime.utc(2026, 12, 20),
        updatePartialNextDueDate: true,
      );

      final updatedPlan = (await expectedRepo.getPlanById(planId))!;
      expect(updatedPlan.name, equals('إيجار الأرض الجديد'));
      final receipts = await expectedRepo.getAllReceipts();
      expect(
        ExpectedIncomeCalculator.toCairoCalendarDate(receipts.single.nextDueDate!),
        equals(DateTime.utc(2026, 12, 20)),
      );
      expect(
        fakeNotif.scheduledReminders.any(
          (e) =>
              e.$1 == NotificationService.expectedIncomeNotificationId(planId) &&
              e.$2 == DateTime(2026, 12, 20, 9, 0, 0),
        ),
        isTrue,
      );
    });

    test('softDeletePlan is rejected after a part with exact Arabic message', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
      );

      await expectLater(
        () => expectedRepo.softDeletePlan(planId),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            equals('استلمت منه ٧,٠٠٠ جنيه، مينفعش يتحذف'),
          ),
        ),
      );

      final plan = await expectedRepo.getPlanById(planId);
      expect(plan!.isDeleted, isFalse);
    });

    test('"مش هستلم الباقي" closes occurrence at received total, drops remainder, advances recurring plan, and cancels reminder', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );

      final remBefore = await expenseRepo.getRemainingOfMonth('2026-06');
      expect(remBefore.remaining, equals(1700000));

      await expectedRepo.closePartialOccurrence(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
      );

      // No new transaction, balance unchanged
      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      final remAfter = await expenseRepo.getRemainingOfMonth('2026-06');
      expect(remAfter.remaining, equals(1700000));

      // Occurrence is closed, recurring plan advances to 2027-06-15
      final receipts = await expectedRepo.getAllReceipts();
      expect(receipts.single.isClosed, isTrue);
      expect(receipts.single.nextDueDate, isNull);
      final plan = (await expectedRepo.getPlanById(planId))!;
      expect(
        ExpectedIncomeCalculator.calculateNextDueDate(
          plan: plan,
          planReceipts: receipts,
        ),
        equals(DateTime.utc(2027, 6, 15)),
      );

      // Remainder reminder cancelled
      expect(
        fakeNotif.scheduledReminders.where(
          (e) => e.$1 == NotificationService.expectedIncomeNotificationId(planId),
        ),
        isEmpty,
      );

      // Editing recurring plan's amount now does NOT change the closed occurrence
      await expectedRepo.updatePlan(
        id: planId,
        name: 'إيجار الأرض',
        amount: 2000000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );
      final summary2026 = ExpectedIncomeCalculator.calculateYearSummary(
        year: 2026,
        plans: await expectedRepo.getAllPlans(),
        receipts: await expectedRepo.getAllReceipts(),
      );
      expect(summary2026.totalExpectedPiastres, equals(700000));
    });

    test('remainder reminder fires on chosen date (offset 0) and handles today after 09:00 even if original catchup ran', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: true,
        reminderOffsetDays: 1, // Plan has 1-day offset, but remainder uses exact chosen date (offset 0)
      );

      // Simulate catchup already sent for original occurrence today (2026-06-15)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('expected_income_catchup_${planId}_2026_6_15', true);

      // User records partial and chooses TODAY (2026-06-15) at 18:00 Cairo (past 09:00)
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 15),
        nextDueDate: DateTime.utc(2026, 6, 15),
      );

      final plan = (await expectedRepo.getPlanById(planId))!;
      final receipts = await expectedRepo.getAllReceipts();
      final partialCatchupKey = 'expected_income_partial_catchup_${planId}_2026_6_15';
      final sched = ExpectedIncomeCalculator.calculateNotificationSchedule(
        plan: plan,
        planReceipts: receipts,
        now: DateTime.utc(2026, 6, 15, 15, 0), // 18:00 Cairo
        allowCatchupToday: !(prefs.getBool(partialCatchupKey) ?? false),
      );

      // Should schedule catchup +3 seconds in Cairo!
      expect(sched, isNotNull);
      expect(sched!.notificationMoment, equals(DateTime(2026, 6, 15, 18, 0, 3)));

      // Completing the occurrence cancels the 2026 partial reminder and advances to 2027
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 15, 5),
      );
      expect(
        fakeNotif.scheduledReminders.where(
          (e) =>
              e.$1 == NotificationService.expectedIncomeNotificationId(planId) &&
              e.$2.year == 2026,
        ),
        isEmpty,
      );
      expect(
        fakeNotif.scheduledReminders.any(
          (e) =>
              e.$1 == NotificationService.expectedIncomeNotificationId(planId) &&
              e.$2 == DateTime(2027, 6, 14, 9, 0, 0),
        ),
        isTrue,
      );
    });

    testWidgets('AddExpectedIncomeScreen locks amount field with note when plan has partial receipt', (tester) async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
        nextDueDate: DateTime.utc(2026, 12, 15),
      );
      final plan = (await expectedRepo.getPlanById(planId))!;

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        wrapApp(container, AddExpectedIncomeScreen(planToEdit: plan)),
      );
      await tester.pumpAndSettle();

      expect(find.text('المبلغ مقفول عشان استلمت جزء منه'), findsOneWidget);
      expect(find.text('ميعاد استلام الباقي'), findsOneWidget);
      final amountField = tester.widget<TextFormField>(find.byType(TextFormField).at(1));
      expect(amountField.enabled, isFalse);
    });

    testWidgets('ExpectedIncomeView menu hides delete, shows "مش هستلم الباقي", and shows "اتقفل" after closing', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 1400000,
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: DateTime(2026, 6, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 6, 15),
        amount: 700000,
        receivedAt: DateTime.utc(2026, 6, 15, 10),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeClockProvider.overrideWithValue(fixedClock),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
          expenseRepositoryProvider.overrideWithValue(expenseRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        wrapApp(container, const Scaffold(body: ExpectedIncomeView())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      expect(find.text('حذف'), findsNothing);
      expect(find.text('تخطّي هذه المرة'), findsNothing);
      expect(find.text('مش هستلم الباقي'), findsOneWidget);

      await tester.tap(find.text('مش هستلم الباقي'));
      await tester.pumpAndSettle();

      expect(
        find.text('هيتقفل على اللي استلمته (٧,٠٠٠ جنيه) ومينفعش يتغيّر'),
        findsOneWidget,
      );

      await tester.tap(find.text('قفل الدفعة'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('تم قفل الدفعة'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('اتقفل'), findsOneWidget);
      expect(find.text('اكتمل'), findsNothing);
    });
  });
}
