// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/domain/exceptions/backup_exceptions.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/domain/models/backup_snapshot.dart';
import 'package:baqy/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:baqy/features/debts/domain/models/debt_item.dart';
import 'package:baqy/features/debts/presentation/screens/debts_tab_screen.dart';
import 'package:baqy/features/expected_income/data/repositories/expected_income_repository_impl.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_frequency.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_plan.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_receipt.dart';
import 'package:baqy/features/expected_income/domain/utils/expected_income_calculator.dart';
import 'package:baqy/features/expected_income/presentation/providers/expected_income_providers.dart';
import 'package:baqy/features/expected_income/presentation/screens/add_expected_income_screen.dart';
import 'package:baqy/features/expected_income/presentation/widgets/expected_income_fab.dart';
import 'package:baqy/features/expected_income/presentation/widgets/expected_income_view.dart';
import 'package:baqy/features/expected_income/presentation/widgets/receive_expected_income_sheet.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/excel_export_service.dart';
import 'package:baqy/features/expenses/data/services/pdf_export_service.dart';
import 'package:baqy/features/expenses/domain/models/transaction_item.dart';
import 'package:baqy/features/expenses/domain/usecases/build_month_export_data_usecase.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/home/presentation/widgets/recent_transactions_section.dart';
import 'package:baqy/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:baqy/features/reminders/domain/models/reminder_item.dart';
import 'package:baqy/features/reminders/presentation/providers/reminder_providers.dart';
import 'package:baqy/features/shell/presentation/screens/appointments_tab.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  int rescheduleExpectedIncomeCalls = 0;
  List<ExpectedIncomePlan> lastPlans = [];
  List<ExpectedIncomeReceipt> lastReceipts = [];
  final List<int> cancelledPlanIds = [];

  @override
  Future<void> rescheduleExpectedIncomes(
    List<ExpectedIncomePlan> plans,
    List<ExpectedIncomeReceipt> receipts,
  ) async {
    rescheduleExpectedIncomeCalls++;
    lastPlans = List.from(plans);
    lastReceipts = List.from(receipts);
  }

  @override
  Future<void> cancelExpectedIncomeNotification(int planId) async {
    cancelledPlanIds.add(planId);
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
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async {
    return [for (var i = 0; i < chunkCount; i++) storedChunks[i]!];
  }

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
  Future<void> deleteBackup(String uid) async {
    storedMeta = null;
    storedChunks.clear();
    _metaController.add(null);
  }

  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
  });

  group('ExpectedIncome Migration v9 -> v10', () {
    late Directory tempDir;
    late File dbFile;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('baqy_expected_income_mig_');
      dbFile = File('${tempDir.path}/v9.db');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('migration from schema v9 to v10 keeps every existing row and creates new tables', () async {
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      raw.execute('PRAGMA user_version = 9;');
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
      raw.execute('''
        CREATE TABLE user_rules (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          keyword TEXT NOT NULL,
          category_id INTEGER NOT NULL REFERENCES categories(id),
          created_at INTEGER NOT NULL DEFAULT 0
        );
      ''');
      raw.execute('''
        CREATE TABLE month_budgets (
          year_month TEXT PRIMARY KEY,
          amount INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE goals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          target_amount INTEGER NOT NULL,
          monthly_saving INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          icon TEXT
        );
      ''');
      raw.execute('''
        CREATE TABLE goal_savings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          goal_id INTEGER NOT NULL REFERENCES goals(id),
          amount INTEGER NOT NULL,
          saved_at INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE reminders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          amount INTEGER NOT NULL,
          due_date INTEGER NOT NULL,
          repeat TEXT NOT NULL,
          lead_days INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE debts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          person_name TEXT NOT NULL,
          direction TEXT NOT NULL,
          total_amount INTEGER NOT NULL,
          due_date INTEGER,
          lead_days INTEGER NOT NULL DEFAULT 2,
          reminder_enabled INTEGER NOT NULL DEFAULT 0,
          archived INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL,
          updated_at INTEGER
        );
      ''');
      raw.execute('''
        CREATE TABLE debt_payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          debt_id INTEGER NOT NULL REFERENCES debts(id),
          amount INTEGER NOT NULL,
          paid_at INTEGER NOT NULL,
          transaction_id INTEGER REFERENCES transactions(id)
        );
      ''');

      raw.execute("INSERT INTO categories (id, name, icon, color, is_default) VALUES (1, 'أكل', 'food', '#4E8B7A', 1);");
      raw.execute("INSERT INTO month_budgets (year_month, amount) VALUES ('2026-12', 1000000);");
      raw.execute("INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) VALUES (1, 15000, 'غداء', 1, 'expense', 'text', 1796112000);");
      raw.execute("INSERT INTO reminders (id, name, amount, due_date, repeat, lead_days) VALUES (1, 'نت', 30000, 1796112000, 'monthly', 2);");
      raw.execute("INSERT INTO debts (id, person_name, direction, total_amount, created_at, updated_at) VALUES (1, 'كريم', 'owe', 50000, 1796112000, 1796112000);");
      raw.close();

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      expect(txs.first.description, equals('غداء'));

      final budgets = await db.select(db.monthBudgets).get();
      expect(budgets.single.amount, equals(1000000));

      final reminders = await db.select(db.reminders).get();
      expect(reminders.single.name, equals('نت'));

      final debts = await db.select(db.debts).get();
      expect(debts.single.personName, equals('كريم'));

      // Verify new tables exist and accept inserts
      final repo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: _FakeNotificationService(),
      );
      final planId = await repo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 5),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );
      final plans = await repo.getAllPlans();
      expect(plans.length, equals(1));
      expect(plans.first.id, equals(planId));
    });
  });

  group('ExpectedIncomeCalculator occurrence, month-end & Cairo boundaries', () {
    ExpectedIncomePlan makePlan({
      int id = 1,
      String name = 'إيجار',
      int amount = 400000,
      required ExpectedIncomeFrequency frequency,
      required DateTime firstDueDate,
      bool reminderEnabled = true,
      int reminderOffsetDays = 1,
      DateTime? deletedAt,
    }) {
      return ExpectedIncomePlan(
        id: id,
        name: name,
        amount: amount,
        frequency: frequency,
        firstDueDate: firstDueDate,
        reminderEnabled: reminderEnabled,
        reminderOffsetDays: reminderOffsetDays,
        createdAt: DateTime.utc(2026, 1, 1),
        deletedAt: deletedAt,
      );
    }

    test('monthly handles 31st month ends and restores 31st after Feb/Apr', () {
      final plan = makePlan(
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2026, 1, 31),
      );

      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 0), DateTime.utc(2026, 1, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 1), DateTime.utc(2026, 2, 28));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 2), DateTime.utc(2026, 3, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 3), DateTime.utc(2026, 4, 30));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 4), DateTime.utc(2026, 5, 31));
    });

    test('quarterly handles 31st month ends', () {
      final plan = makePlan(
        frequency: ExpectedIncomeFrequency.quarterly,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2026, 1, 31),
      );

      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 0), DateTime.utc(2026, 1, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 1), DateTime.utc(2026, 4, 30));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 2), DateTime.utc(2026, 7, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 3), DateTime.utc(2026, 10, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 4), DateTime.utc(2027, 1, 31));
    });

    test('semiannual handles 6-month intervals and 31st month ends', () {
      final plan = makePlan(
        frequency: ExpectedIncomeFrequency.semiannual,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2025, 8, 31),
      );

      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 0), DateTime.utc(2025, 8, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 1), DateTime.utc(2026, 2, 28));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 2), DateTime.utc(2026, 8, 31));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 3), DateTime.utc(2027, 2, 28));
    });

    test('yearly handles leap day Feb 29 across non-leap and leap years', () {
      final plan = makePlan(
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2024, 2, 29),
      );

      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 0), DateTime.utc(2024, 2, 29));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 1), DateTime.utc(2025, 2, 28));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 2), DateTime.utc(2026, 2, 28));
      expect(ExpectedIncomeCalculator.occurrenceAtIndex(plan, 4), DateTime.utc(2028, 2, 29));
    });

    test('once has only index 0 and returns null nextDue after receipt', () {
      final plan = makePlan(
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2026, 5, 10),
      );

      expect(
        ExpectedIncomeCalculator.calculateNextDueDate(plan: plan, planReceipts: const []),
        DateTime.utc(2026, 5, 10),
      );

      final receipt = ExpectedIncomeReceipt(
        id: 1,
        planId: 1,
        dueDate: ExpectedIncomeCalculator.cairoDateToUtc(2026, 5, 10),
        status: 'received',
        receivedAmount: 400000,
        receivedAt: DateTime.utc(2026, 5, 10, 12),
      );

      expect(
        ExpectedIncomeCalculator.calculateNextDueDate(plan: plan, planReceipts: [receipt]),
        isNull,
      );
    });

    test('Cairo time boundaries accurately determine today, overdue days, and year-end rollover', () {
      // 2026-03-31 22:30 UTC == 2026-04-01 00:30 Africa/Cairo (UTC+2)
      final cairoApril1 = DateTime.utc(2026, 3, 31, 22, 30);
      final plan = makePlan(
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2026, 3, 31),
      );

      final upcoming = ExpectedIncomeCalculator.buildUpcomingList(
        plans: [plan],
        receipts: const [],
        now: cairoApril1,
      );

      expect(upcoming.length, equals(1));
      expect(upcoming.first.dueDate, DateTime.utc(2026, 3, 31));
      expect(upcoming.first.overdueDays, equals(1)); // Overdue by 1 day in Cairo!

      // 2026-12-31 22:30 UTC == 2027-01-01 00:30 Africa/Cairo
      final planNewYear = makePlan(
        id: 2,
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: DateTime.utc(2026, 12, 31, 22, 30),
      );
      final summary2026 = ExpectedIncomeCalculator.calculateYearSummary(
        year: 2026,
        plans: [planNewYear],
        receipts: const [],
      );
      final summary2027 = ExpectedIncomeCalculator.calculateYearSummary(
        year: 2027,
        plans: [planNewYear],
        receipts: const [],
      );

      expect(summary2026.totalExpectedPiastres, equals(0));
      expect(summary2027.totalExpectedPiastres, equals(400000));
      expect(summary2027.monthlyTotalsPiastres[0], equals(400000)); // Jan 2027
    });

    test('notification schedule uses 0, 1, or 3 days offset at 09:00 Cairo', () {
      final due = ExpectedIncomeCalculator.cairoDateToUtc(2026, 11, 15);
      final nowBefore = DateTime.utc(2026, 11, 1, 8, 0);

      for (final offset in [0, 1, 3]) {
        final plan = makePlan(
          frequency: ExpectedIncomeFrequency.once,
          firstDueDate: due,
          reminderEnabled: true,
          reminderOffsetDays: offset,
        );
        final sched = ExpectedIncomeCalculator.calculateNotificationSchedule(
          plan: plan,
          planReceipts: const [],
          now: nowBefore,
        );
        expect(sched, isNotNull);
        expect(sched!.notificationMoment, DateTime(2026, 11, 15 - offset, 9, 0, 0));
      }
    });
  });

  group('ExpectedIncomeRepository & Expense Integration', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpectedIncomeRepositoryImpl expectedRepo;
    late ExpenseRepositoryImpl expenseRepo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      expectedRepo = ExpectedIncomeRepositoryImpl(db, notificationService: fakeNotif);
      expenseRepo = ExpenseRepositoryImpl(db);
      await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 1000000); // 10,000 EGP
    });

    tearDown(() async {
      await db.close();
    });

    test('creating a plan does NOT change remaining until confirmed', () async {
      await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: true,
        reminderOffsetDays: 1,
      );

      final rem = await expenseRepo.getRemainingOfMonth('2026-12');
      expect(rem.income, equals(0));
      expect(rem.remaining, equals(1000000));
    });

    test('"استلمت" creates ONE income, updates remaining once, and double-tap creates only ONE', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final due = DateTime.utc(2026, 12, 1);
      final receivedAt = DateTime.utc(2026, 12, 1, 12, 0);

      // Simulate double-tap (concurrent calls)
      await Future.wait([
        expectedRepo.confirmReceipt(
          planId: planId,
          dueDate: due,
          amount: 400000,
          receivedAt: receivedAt,
        ),
        expectedRepo.confirmReceipt(
          planId: planId,
          dueDate: due,
          amount: 400000,
          receivedAt: receivedAt,
        ),
      ]);

      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      expect(txs.first.kind, equals('income'));
      expect(txs.first.source, equals('expected_income'));
      expect(txs.first.amount, equals(400000));

      final receipts = await expectedRepo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.status, equals('received'));
      expect(receipts.first.transactionId, equals(txs.first.id));

      final rem = await expenseRepo.getRemainingOfMonth('2026-12');
      expect(rem.income, equals(400000));
      expect(rem.remaining, equals(1400000)); // 10,000 + 4,000 = 14,000 EGP
    });

    test('skip creates NO income transaction and moves nextDue to next occurrence', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار العربية',
        amount: 250000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.skipOccurrence(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 1),
      );

      final txs = await db.select(db.transactions).get();
      expect(txs, isEmpty);

      final rem = await expenseRepo.getRemainingOfMonth('2026-12');
      expect(rem.income, equals(0));
      expect(rem.remaining, equals(1000000));

      final plan = await expectedRepo.getPlanById(planId);
      final receipts = await expectedRepo.getAllReceipts();
      final nextDue = ExpectedIncomeCalculator.calculateNextDueDate(
        plan: plan!,
        planReceipts: receipts,
      );
      expect(nextDue, DateTime.utc(2027, 1, 1));
    });

    test('edit changes only future occurrences and keeps past receipts intact', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 1, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 1, 15),
        amount: 400000,
        receivedAt: DateTime.utc(2026, 1, 15, 12),
      );

      // Edit amount to 5,000 EGP
      await expectedRepo.updatePlan(
        id: planId,
        name: 'إيجار الشقة الجديد',
        amount: 500000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 1, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final receipts = await expectedRepo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect(receipts.first.receivedAmount, equals(400000)); // Past kept at 4,000

      final plans = await expectedRepo.getAllPlans();
      final summary = ExpectedIncomeCalculator.calculateYearSummary(
        year: 2026,
        plans: plans,
        receipts: receipts,
      );
      // Jan = 4,000 (received) + Feb..Dec (11 months * 5,000 = 55,000) -> 59,000 EGP
      expect(summary.monthlyTotalsPiastres[0], equals(400000));
      expect(summary.monthlyTotalsPiastres[1], equals(500000));
      expect(summary.totalExpectedPiastres, equals(5900000));
    });

    test('soft delete removes future occurrences, cancels notification, and keeps already created income', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الأرض',
        amount: 3600000,
        frequency: ExpectedIncomeFrequency.yearly,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: true,
        reminderOffsetDays: 1,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 1),
        amount: 3600000,
        receivedAt: DateTime.utc(2026, 12, 1, 12),
      );

      await expectedRepo.softDeletePlan(planId);

      expect(fakeNotif.cancelledPlanIds, contains(planId));

      final activePlans = await expectedRepo.getAllPlans(includeDeleted: false);
      expect(activePlans, isEmpty);

      final allPlans = await expectedRepo.getAllPlans(includeDeleted: true);
      final receipts = await expectedRepo.getAllReceipts();
      final upcoming = ExpectedIncomeCalculator.buildUpcomingList(
        plans: allPlans,
        receipts: receipts,
        now: DateTime.utc(2027, 1, 1),
      );
      expect(upcoming, isEmpty);

      // Already created income transaction & remaining MUST stay intact
      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      final rem = await expenseRepo.getRemainingOfMonth('2026-12');
      expect(rem.income, equals(3600000));
      expect(rem.remaining, equals(4600000));
    });

    test('second tap and double-tap around Cairo midnight create nothing extra', () async {
      final repo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => DateTime.utc(2026, 12, 2, 10, 0),
      );
      final planId = await repo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 2),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      // Store a receipt whose dueDate in DB has a time part around Cairo midnight
      // (2026-12-01 22:30 UTC == 2026-12-02 00:30 Cairo -> calendar date Dec 2!)
      await repo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 1, 22, 30),
        amount: 400000,
        receivedAt: DateTime.utc(2026, 12, 2, 10, 0),
      );

      // Second tap passing canonical midnight UTC for Dec 2 -> must do nothing!
      await repo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 2, 0, 0),
        amount: 400000,
        receivedAt: DateTime.utc(2026, 12, 2, 10, 5),
      );

      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      final receipts = await repo.getAllReceipts();
      expect(receipts.length, equals(1));
      expect((await expenseRepo.getRemainingOfMonth('2026-12')).remaining, 1400000);
    });

    test('ExpenseRepository refuses edit/delete of expected_income transactions', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 1),
        amount: 400000,
        receivedAt: DateTime.utc(2026, 12, 1, 12),
      );

      final tx = (await db.select(db.transactions).get()).single;
      expect(
        () => expenseRepo.updateTransaction(
          id: tx.id,
          amount: 100,
          description: 'hack',
          categoryId: tx.categoryId,
        ),
        throwsUnsupportedError,
      );
      expect(
        () => expenseRepo.deleteTransaction(tx.id),
        throwsUnsupportedError,
      );
    });

    test('year summary totals count received without duplicating and respect Cairo month boundaries', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 1, 31),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      // Temporarily raise plan to 4,500 EGP so March can receive 4,500 EGP without exceeding remaining,
      // then set back to 4,000 EGP for remaining months.
      await expectedRepo.updatePlan(
        id: planId,
        name: 'إيجار',
        amount: 450000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 1, 31),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      // Receive March 31 occurrence at 2026-03-31 22:30 UTC (== 2026-04-01 00:30 Cairo -> April!)
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 3, 31),
        amount: 450000,
        receivedAt: DateTime.utc(2026, 3, 31, 22, 30),
      );

      await expectedRepo.updatePlan(
        id: planId,
        name: 'إيجار',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 1, 31),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      // Skip Feb 28
      await expectedRepo.skipOccurrence(
        planId: planId,
        dueDate: DateTime.utc(2026, 2, 28),
      );

      final plans = await expectedRepo.getAllPlans();
      final receipts = await expectedRepo.getAllReceipts();
      final summary = ExpectedIncomeCalculator.calculateYearSummary(
        year: 2026,
        plans: plans,
        receipts: receipts,
      );

      // Jan = 4,000; Feb = 0 (skipped); Mar = 0 (receipted, received in Apr); Apr = 4,000 (Apr planned) + 4,500 (Mar received in Cairo Apr) = 8,500; May..Dec = 8*4,000 = 32,000
      expect(summary.monthlyTotalsPiastres[0], equals(400000));
      expect(summary.monthlyTotalsPiastres[1], equals(0));
      expect(summary.monthlyTotalsPiastres[2], equals(0));
      expect(summary.monthlyTotalsPiastres[3], equals(850000));
      expect(summary.totalExpectedPiastres, equals(4450000));
    });
  });

  group('Backup & Restore with Expected Income', () {
    late AppDatabase db;
    late _FakeBackupRemoteDataSource remote;
    late BackupRepositoryImpl backupRepo;
    late _FakeNotificationService fakeNotif;
    late ExpectedIncomeRepositoryImpl expectedRepo;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      remote = _FakeBackupRemoteDataSource();
      backupRepo = BackupRepositoryImpl(remote);
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expectedRepo = ExpectedIncomeRepositoryImpl(db, notificationService: fakeNotif);
    });

    tearDown(() async {
      await db.close();
    });

    test('backup roundtrip preserves expected_income_plans and expected_income_receipts', () async {
      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: true,
        reminderOffsetDays: 1,
      );
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 1),
        amount: 400000,
        receivedAt: DateTime.utc(2026, 12, 1, 12),
      );

      expect(await backupRepo.hasUserData(db), isTrue);
      final snapshot = await backupRepo.exportSnapshot(db);
      expect(snapshot.schemaVersion, equals(db.schemaVersion));
      expect(snapshot.tables['expected_income_plans']!.length, equals(1));
      expect(snapshot.tables['expected_income_receipts']!.length, equals(1));

      await db.clearAllData();
      expect(await expectedRepo.getAllPlans(includeDeleted: true), isEmpty);
      expect(await expectedRepo.getAllReceipts(), isEmpty);

      await backupRepo.restoreFromSnapshot(snapshot: snapshot, db: db);
      final restoredPlans = await expectedRepo.getAllPlans(includeDeleted: true);
      final restoredReceipts = await expectedRepo.getAllReceipts();
      expect(restoredPlans.length, equals(1));
      expect(restoredPlans.first.name, equals('إيجار الشقة'));
      expect(restoredReceipts.length, equals(1));
      expect(restoredReceipts.first.receivedAmount, equals(400000));
    });

    test('restoring an older v9 snapshot without expected income tables succeeds with empty tables', () async {
      final catRows = await db.select(db.categories).get();
      final olderSnapshot = BackupSnapshot(
        schemaVersion: 9,
        createdAt: DateTime.utc(2026, 11, 1),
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
          'month_budgets': [
            {'year_month': '2026-11', 'amount': 500000},
          ],
          'transactions': const [],
          'user_rules': const [],
          'goals': const [],
          'goal_savings': const [],
          'reminders': const [],
          'debts': const [],
          'debt_payments': const [],
        },
      );

      await backupRepo.restoreFromSnapshot(snapshot: olderSnapshot, db: db);
      expect(await expectedRepo.getAllPlans(includeDeleted: true), isEmpty);
      expect(await expectedRepo.getAllReceipts(), isEmpty);
      final budgets = await db.select(db.monthBudgets).get();
      expect(budgets.single.amount, equals(500000));
    });

    test('restoring a newer schema snapshot throws NewerSchemaVersionException', () async {
      final newerSnapshot = BackupSnapshot(
        schemaVersion: 99,
        createdAt: DateTime.utc(2027, 1, 1),
        tables: const {},
      );

      expect(
        () => backupRepo.restoreFromSnapshot(snapshot: newerSnapshot, db: db),
        throwsA(isA<NewerSchemaVersionException>()),
      );
    });
  });

  group('ExpectedIncome Widget Tests', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpectedIncomeRepositoryImpl expectedRepo;
    late ReminderRepositoryImpl reminderRepo;
    late ExpenseRepositoryImpl expenseRepo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      expectedRepo = ExpectedIncomeRepositoryImpl(db, notificationService: fakeNotif);
      reminderRepo = ReminderRepositoryImpl(db, notificationService: fakeNotif);
      expenseRepo = ExpenseRepositoryImpl(db);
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

    testWidgets('AppointmentsTab switches between اشتراكات and دخل متوقع and shows empty state & items', (tester) async {
      final now = ExpectedIncomeCalculator.nowInCairo();
      final twoDaysAgo = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2));

      await expectedRepo.addPlan(
        name: 'إيجار العربية',
        amount: 250000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: twoDaysAgo,
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
          reminderRepositoryProvider.overrideWithValue(reminderRepo),
          expenseRepositoryProvider.overrideWithValue(expenseRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(wrapApp(container, const AppointmentsTab()));
      await tester.pumpAndSettle();

      // Default tab is اشتراكات
      expect(find.text('اشتراكات'), findsOneWidget);
      expect(find.text('دخل متوقع'), findsOneWidget);
      expect(find.text('نظم التزاماتك وفواتيرك'), findsOneWidget);

      // Switch to دخل متوقع
      await tester.tap(find.text('دخل متوقع'));
      await tester.pumpAndSettle();

      expect(find.text('الجاي قريب'), findsOneWidget);
      expect(find.text('إيجار العربية'), findsOneWidget);
      expect(find.text('متأخر يومين'), findsOneWidget);
      expect(find.text('استلمت'), findsOneWidget);
      expect(find.text('+ ضيف دخل متوقع'), findsNothing);
    });

    testWidgets('ReceiveExpectedIncomeSheet shows remaining preview and confirms receipt', (tester) async {
      final cairoNow = ExpectedIncomeCalculator.nowInCairo();
      final ym = '${cairoNow.year}-${cairoNow.month.toString().padLeft(2, '0')}';
      await expenseRepo.setMonthBudget(yearMonth: ym, amount: 1000000); // 10,000 EGP

      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000, // 4,000 EGP
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(cairoNow.year, cairoNow.month, cairoNow.day),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final plan = (await expectedRepo.getPlanById(planId))!;
      final item = ExpectedIncomeCalculator.buildUpcomingList(
        plans: [plan],
        receipts: const [],
      ).first;

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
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
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('إيجار الشقة'), findsOneWidget);
      expect(find.text('المتبقي هيبقى من ١٠,٠٠٠ جنيه إلى ١٤,٠٠٠ جنيه'), findsOneWidget);
      expect(find.text('تأكيد الاستلام'), findsOneWidget);
      expect(find.text('لسه'), findsOneWidget);

      await tester.tap(find.text('تأكيد الاستلام'));
      await tester.pumpAndSettle();

      final rem = await expenseRepo.getRemainingOfMonth(ym);
      expect(rem.remaining, equals(1400000));
    });

    testWidgets('RecentTransactionsSection shows expected_income locked message and no edit/delete', (tester) async {
      final tx = TransactionItem(
        id: 55,
        amount: 400000,
        description: 'إيجار الشقة',
        categoryId: 1,
        kind: 'income',
        source: 'expected_income',
        createdAt: DateTime.utc(2026, 12, 1, 10),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        wrapApp(
          container,
          Scaffold(
            body: RecentTransactionsSection(transactions: [tx]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('إيجار الشقة'));
      await tester.pumpAndSettle();

      expect(
        find.text('المعاملة دي جاية من الدخل المتوقع، لإدارتها روح لصفحة المواعيد'),
        findsOneWidget,
      );
      expect(find.text('تعديل العملية'), findsNothing);
      expect(find.text('حذف العملية'), findsNothing);
    });
  });

  group('3e) Receive Only What Is Due (Current or Past Cairo Month)', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpenseRepositoryImpl expenseRepo;
    late ReminderRepositoryImpl reminderRepo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      expenseRepo = ExpenseRepositoryImpl(db);
      reminderRepo = ReminderRepositoryImpl(db, notificationService: fakeNotif);
    });

    tearDown(() async {
      await db.close();
    });

    test('direct confirmReceipt for next month is rejected and creates no transaction or receipt', () async {
      final repo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => DateTime.utc(2026, 12, 1, 10, 0),
      );
      await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 1000000);

      final planId = await repo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2027, 1, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectLater(
        () => repo.confirmReceipt(
          planId: planId,
          dueDate: DateTime.utc(2027, 1, 15),
          amount: 400000,
          receivedAt: DateTime.utc(2026, 12, 1, 10, 0),
        ),
        throwsArgumentError,
      );

      expect(await repo.getAllReceipts(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect((await expenseRepo.getRemainingOfMonth('2026-12')).remaining, equals(1000000));
    });

    test('Cairo month-end boundary enforces due-month check at 23:30 vs 00:30 Cairo', () async {
      // 21:30 UTC on Nov 30 == 23:30 Nov 30 in Cairo -> Dec 1 is still next month (rejected)
      final novRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => DateTime.utc(2026, 11, 30, 21, 30),
      );
      final planId = await novRepo.addPlan(
        name: 'إيجار',
        amount: 300000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 12, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      await expectLater(
        () => novRepo.confirmReceipt(
          planId: planId,
          dueDate: DateTime.utc(2026, 12, 1),
          amount: 300000,
          receivedAt: DateTime.utc(2026, 11, 30, 21, 30),
        ),
        throwsArgumentError,
      );

      // 22:30 UTC on Nov 30 == 00:30 Dec 1 in Cairo -> Dec 1 is current Cairo month (accepted)
      final decRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => DateTime.utc(2026, 11, 30, 22, 30),
      );
      final receiptId = await decRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(2026, 12, 1),
        amount: 300000,
        receivedAt: DateTime.utc(2026, 11, 30, 22, 30),
      );
      expect(receiptId, greaterThan(0));
    });

    test('overdue occurrence from a past month can still be received', () async {
      final repo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: () => DateTime.utc(2026, 12, 5, 10, 0),
      );

      final planId = await repo.addPlan(
        name: 'إيجار متأخر',
        amount: 250000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: DateTime(2026, 10, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final upcoming = ExpectedIncomeCalculator.buildUpcomingList(
        plans: await repo.getAllPlans(),
        receipts: await repo.getAllReceipts(),
        now: DateTime.utc(2026, 12, 5, 10, 0),
      );
      expect(upcoming.single.canReceive, isTrue);
      expect(upcoming.single.isOverdue, isTrue);

      await repo.confirmReceipt(
        planId: planId,
        dueDate: upcoming.single.dueDate,
        amount: 250000,
        receivedAt: DateTime.utc(2026, 12, 5, 10, 0),
      );

      final txs = await db.select(db.transactions).get();
      expect(txs.length, equals(1));
      expect(txs.single.amount, equals(250000));
    });

    testWidgets('monthly plan received for this month shows next month as "جاي في <شهر>" without "استلمت" button', (tester) async {
      DateTime fixedClock() => DateTime.utc(2026, 6, 15, 10, 0);
      final expectedRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
        clock: fixedClock,
      );
      final cairoNow = ExpectedIncomeCalculator.nowInCairo(fixedClock());
      final thisMonthFirst = DateTime(cairoNow.year, cairoNow.month, 1);
      final nextMonthNumber = cairoNow.month + 1; // 7 (يوليو)
      final nextMonthName = ArabicDateHelper.getMonthName(nextMonthNumber);

      final planId = await expectedRepo.addPlan(
        name: 'إيجار الشقة',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: thisMonthFirst,
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeClockProvider.overrideWithValue(fixedClock),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
          reminderRepositoryProvider.overrideWithValue(reminderRepo),
          expenseRepositoryProvider.overrideWithValue(expenseRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AppointmentsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('دخل متوقع'));
      await tester.pumpAndSettle();

      // Current month occurrence shows the "استلمت" button
      expect(find.text('إيجار الشقة'), findsOneWidget);
      expect(find.text('استلمت'), findsOneWidget);

      // Receive current month's occurrence
      await expectedRepo.confirmReceipt(
        planId: planId,
        dueDate: DateTime.utc(cairoNow.year, cairoNow.month, 1),
        amount: 400000,
        receivedAt: cairoNow.toUtc(),
      );
      await tester.pumpAndSettle();

      // Next month appears as "جاي في <اسم الشهر>" with NO "استلمت" button
      expect(find.text('إيجار الشقة'), findsOneWidget);
      expect(find.text('جاي في $nextMonthName'), findsOneWidget);
      expect(find.text('استلمت'), findsNothing);
    });
  });

  group('Year Scoping, Backlog Prevention, Past Archive, Date Picker & Export Fixes', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpenseRepositoryImpl expenseRepo;
    late DebtRepositoryImpl debtRepo;
    late ReminderRepositoryImpl reminderRepo;
    late Uint8List cairoRegularBytes;
    late Uint8List cairoBoldBytes;

    setUpAll(() {
      cairoRegularBytes = File('assets/fonts/Cairo-Regular.ttf').readAsBytesSync();
      cairoBoldBytes = File('assets/fonts/Cairo-Bold.ttf').readAsBytesSync();
    });

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expenseRepo = ExpenseRepositoryImpl(db);
      debtRepo = DebtRepositoryImpl(db, fakeNotif);
      reminderRepo = ReminderRepositoryImpl(db, notificationService: fakeNotif);
    });

    tearDown(() async {
      await db.close();
    });

    test('old first-due dates (2000 / 2024) create no occurrences before plan creation year', () {
      final plan2000 = ExpectedIncomePlan(
        id: 1,
        name: 'قديم ٢٠٠٠',
        amount: 300000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2000, 3, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
        createdAt: DateTime.utc(2026, 12, 1),
      );
      final plan2024Once = ExpectedIncomePlan(
        id: 2,
        name: 'مرة واحدة ٢٠٢٤',
        amount: 500000,
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2024, 5, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
        createdAt: DateTime.utc(2026, 12, 1),
      );

      // Summary for 2000, 2024, 2025 must all be 0!
      for (final y in [2000, 2024, 2025]) {
        final s = ExpectedIncomeCalculator.calculateYearSummary(
          year: y,
          plans: [plan2000, plan2024Once],
          receipts: const [],
        );
        expect(s.totalExpectedPiastres, equals(0));
      }

      // Upcoming list for 2026 starts at Jan 2026 (NOT 2000 or 2024!)
      final upcoming = ExpectedIncomeCalculator.buildUpcomingList(
        plans: [plan2000, plan2024Once],
        receipts: const [],
        targetYear: 2026,
        now: DateTime.utc(2026, 12, 1, 10),
      );
      expect(upcoming.length, equals(1));
      expect(upcoming.first.dueDate, DateTime.utc(2026, 1, 15));
    });

    test('selected year shows only its own occurrences and availableYears never includes future years', () {
      final plan = ExpectedIncomePlan(
        id: 1,
        name: 'إيجار',
        amount: 400000,
        frequency: ExpectedIncomeFrequency.monthly,
        firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(2026, 12, 15),
        reminderEnabled: false,
        reminderOffsetDays: 0,
        createdAt: DateTime.utc(2026, 12, 1),
      );

      // Once Dec 2026 is received, 2026 upcoming list has nothing left (2027-01-15 belongs to 2027)
      final receiptDec = ExpectedIncomeReceipt(
        id: 1,
        planId: 1,
        dueDate: DateTime.utc(2026, 12, 15),
        status: 'received',
        receivedAmount: 400000,
        receivedAt: DateTime.utc(2026, 12, 15, 10),
      );
      final upcoming2026 = ExpectedIncomeCalculator.buildUpcomingList(
        plans: [plan],
        receipts: [receiptDec],
        targetYear: 2026,
        now: DateTime.utc(2026, 12, 15, 12),
      );
      expect(upcoming2026, isEmpty);

      // Future year receipts or plans never add future years to availableYears
      final futureReceipt = ExpectedIncomeReceipt(
        id: 2,
        planId: 1,
        dueDate: DateTime.utc(2028, 1, 15),
        status: 'skipped',
      );
      final pastReceipt2024 = ExpectedIncomeReceipt(
        id: 3,
        planId: 1,
        dueDate: DateTime.utc(2024, 6, 15),
        status: 'received',
        receivedAmount: 200000,
        receivedAt: DateTime.utc(2024, 6, 15, 10),
      );

      final years = ExpectedIncomeCalculator.availableYears(
        receipts: [receiptDec, futureReceipt, pastReceipt2024],
        now: DateTime.utc(2026, 12, 1, 10),
      );
      expect(years, equals([2024, 2026]));
    });

    testWidgets('AppointmentsTab: receive moves item to "اتستلم" with no undo, forward arrow disabled at current year, past year is read-only', (tester) async {
      final expectedRepo = ExpectedIncomeRepositoryImpl(
        db,
        notificationService: fakeNotif,
      );
      final cairoNow = ExpectedIncomeCalculator.nowInCairo();
      final pastYear = cairoNow.year - 1;

      // Insert a legacy plan created in pastYear with a received receipt in pastYear
      final pastPlanId = await db.into(db.expectedIncomePlans).insert(
        ExpectedIncomePlansCompanion.insert(
          name: 'إيجار قديم',
          amount: 200000,
          frequency: 'monthly',
          firstDueDate: ExpectedIncomeCalculator.cairoDateToUtc(pastYear, 6, 1),
          createdAt: DateTime.utc(pastYear, 1, 1),
        ),
      );
      await db.into(db.expectedIncomeReceipts).insert(
        ExpectedIncomeReceiptsCompanion.insert(
          planId: pastPlanId,
          dueDate: ExpectedIncomeCalculator.cairoDateToUtc(pastYear, 6, 1),
          status: 'received',
          receivedAmount: const Value(200000),
          receivedAt: Value(DateTime.utc(pastYear, 6, 1, 12)),
        ),
      );
      await db.into(db.expectedIncomeReceipts).insert(
        ExpectedIncomeReceiptsCompanion.insert(
          planId: pastPlanId,
          dueDate: ExpectedIncomeCalculator.cairoDateToUtc(pastYear, 7, 1),
          status: 'skipped',
        ),
      );

      // Current year one-time plan due this month
      final currentPlanId = await expectedRepo.addPlan(
        name: 'مكافأة الشهر',
        amount: 500000,
        frequency: ExpectedIncomeFrequency.once,
        firstDueDate: DateTime(cairoNow.year, cairoNow.month, 1),
        reminderEnabled: false,
        reminderOffsetDays: 0,
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
          reminderRepositoryProvider.overrideWithValue(reminderRepo),
          expenseRepositoryProvider.overrideWithValue(expenseRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AppointmentsTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('دخل متوقع'));
      await tester.pumpAndSettle();

      // Trying to go forward beyond current year does nothing
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();
      expect(container.read(expectedIncomeSelectedYearProvider), equals(cairoNow.year));

      // Receive current plan -> moves out of "الجاي قريب" and into "اتستلم" with NO undo
      await expectedRepo.confirmReceipt(
        planId: currentPlanId,
        dueDate: DateTime.utc(cairoNow.year, cairoNow.month, 1),
        amount: 500000,
        receivedAt: cairoNow.toUtc(),
      );
      await tester.pumpAndSettle();

      expect(find.text('اتستلم'), findsOneWidget);
      expect(find.text('مكافأة الشهر'), findsOneWidget);
      expect(find.text('استلمت'), findsNothing);
      expect(find.text('تراجع'), findsNothing);

      // Navigate back to past archive year
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();
      expect(container.read(expectedIncomeSelectedYearProvider), equals(pastYear));

      // Past year is read-only archive: shows received and skipped, NO "استلمت", NO menu, NO "+ ضيف دخل متوقع"
      expect(find.text('سجل السنة'), findsOneWidget);
      expect(find.text('تم التخطّي'), findsOneWidget);
      expect(find.text('استلمت'), findsNothing);
      expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
      expect(find.text('+ ضيف دخل متوقع'), findsNothing);
    });

    testWidgets(
      'ExpectedIncomeFab renders circular + in current year and hides on past archive year',
      (tester) async {
        DateTime fixedClock() => DateTime.utc(2026, 6, 15, 10, 0);
        final container = ProviderContainer(
          overrides: [
            expectedIncomeClockProvider.overrideWithValue(fixedClock),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: ExpectedIncomeFab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.add), findsOneWidget);

        // Switching to a past year hides the + FAB
        container.read(expectedIncomeSelectedYearProvider.notifier).selectYear(2025);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.add), findsNothing);
      },
    );

    testWidgets('AddExpectedIncomeScreen date picker restricts dates to Jan 1 - Dec 31 of current year', (tester) async {
      final cairoNow = ExpectedIncomeCalculator.nowInCairo();
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AddExpectedIncomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();

      final datePicker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(datePicker.firstDate, equals(DateTime(cairoNow.year, 1, 1)));
      expect(datePicker.lastDate, equals(DateTime(cairoNow.year, 12, 31)));
    });

    testWidgets('DebtsTabScreen no longer shows expected income shortcut card', (tester) async {
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const DebtsTabScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('فلوس جاية؟ شوف الدخل المتوقع'), findsNothing);
    });

    test('PDF and Excel export: income rows show category "دخل", expense rows unchanged, and debt movements have date/type/personName/amount with paid_at', () async {
      const targetYm = '2026-08';
      final cairoLoc = tz.getLocation('Africa/Cairo');
      final cats = await expenseRepo.getCategories();
      final food = cats.firstWhere((c) => c.name == 'أكل');

      await expenseRepo.setMonthBudget(yearMonth: targetYm, amount: 10000 * 100);

      // Expense transaction in "أكل" (must keep "أكل")
      await expenseRepo.addTransaction(
        amount: 200 * 100,
        description: 'غداء',
        categoryId: food.id,
        kind: 'expense',
        source: 'text',
        createdAt: tz.TZDateTime(cairoLoc, 2026, 8, 5, 14, 0).toUtc(),
      );

      // Income transaction stored with arbitrary first category (must export category "دخل"!)
      await expenseRepo.addTransaction(
        amount: 4000 * 100,
        description: 'إيجار الشقة',
        categoryId: food.id,
        kind: 'income',
        source: 'expected_income',
        createdAt: tz.TZDateTime(cairoLoc, 2026, 8, 6, 10, 0).toUtc(),
      );

      // Debt created on Aug 10, payment recorded on Aug 18 at 23:30 UTC (== Aug 19 02:30 Cairo DST!)
      final debtId = await debtRepo.addDebt(
        personName: 'سعيد',
        direction: 'owe',
        totalAmount: 1000 * 100,
      );
      await (db.update(db.debts)..where((d) => d.id.equals(debtId))).write(
        DebtsCompanion(
          createdAt: Value(tz.TZDateTime(cairoLoc, 2026, 8, 10, 12, 0).toUtc()),
        ),
      );
      await debtRepo.recordPayment(
        debtId: debtId,
        amount: 300 * 100,
        paidAt: DateTime.utc(2026, 8, 18, 22, 30), // Aug 19 01:30 Cairo (UTC+3 DST)
      );

      final buildExport = BuildMonthExportDataUseCase(expenseRepo);
      final data = await buildExport(
        yearMonth: targetYm,
        formatDayName: (_) => 'الأربعاء',
        formatTime: (_) => '12:00',
        typeExpenseLabel: 'مصروف',
        typeIncomeLabel: 'دخل',
        typeSavingLabel: 'تحويش',
        monthTitle: 'أغسطس ٢٠٢٦',
        categoryIncomeLabel: 'دخل',
      );

      expect(data, isNotNull);
      final incomeRow = data!.transactions.firstWhere((t) => t.kind == 'income');
      final expenseRow = data.transactions.firstWhere((t) => t.kind == 'expense');
      expect(incomeRow.categoryName, equals('دخل'));
      expect(incomeRow.description, equals('إيجار الشقة'));
      expect(expenseRow.categoryName, equals('أكل'));

      // Debt movements: debt creation on 2026-08-10 and payment using paid_at on 2026-08-19 (Cairo)
      expect(data.debtMovements.length, equals(2));
      expect(data.debtMovements[0].kind, equals('debt_borrowed'));
      expect(data.debtMovements[0].personName, equals('سعيد'));
      expect(data.debtMovements[0].dateText, equals('2026-08-10'));
      expect(data.debtMovements[0].signedAmount, equals(1000 * 100));

      expect(data.debtMovements[1].kind, equals('debt_repaid'));
      expect(data.debtMovements[1].personName, equals('سعيد'));
      expect(data.debtMovements[1].dateText, equals('2026-08-19'));
      expect(data.debtMovements[1].signedAmount, equals(-300 * 100));

      final labels = {
        'appName': 'باقي',
        'appTitle': 'باقي',
        'currencyEgp': 'جنيه',
        'exportSummaryTitle': 'ملخص الشهر',
        'exportTotalExpenses': 'إجمالي المصاريف',
        'exportTotalIncome': 'إجمالي الدخل',
        'exportMonthBudget': 'ميزانية الشهر',
        'exportRemainingAmount': 'المبلغ المتبقي',
        'exportOperationsCount': 'عدد العمليات',
        'exportCreatedAt': 'تاريخ الإنشاء',
        'exportSheetSummary': 'ملخص',
        'exportSheetOperations': 'العمليات',
        'exportChartCategoryExpenses': 'توزيع المصاريف حسب التصنيف',
        'exportChartDailyExpenses': 'المصاريف اليومية خلال الشهر',
        'exportChartCategoryPercentage': 'نسبة كل تصنيف من المصاريف',
        'exportColCategory': 'التصنيف',
        'exportColOperationsCount': 'عدد العمليات',
        'exportColTotal': 'الإجمالي',
        'exportColPercentage': 'النسبة',
        'exportColDate': 'التاريخ',
        'exportColDay': 'اليوم',
        'exportColTime': 'الوقت',
        'exportColDescription': 'البيان / الملاحظة',
        'exportColType': 'النوع',
        'exportColAmount': 'المبلغ',
        'exportColPersonName': 'الاسم',
        'exportTypeExpense': 'مصروف',
        'exportTypeIncome': 'دخل',
        'exportCategoryIncome': 'دخل',
        'exportTypeSaving': 'تحويش',
        'exportPageOf': 'صفحة {current} من {total}',
        'debtMovementCardTitle': 'حركة الديون',
        'debtSummaryLent': 'سلّفت',
        'debtSummaryBorrowed': 'استلفت',
        'debtSummaryRepaid': 'سدّدت',
        'debtSummaryReceivedBack': 'اتسدّد لي',
        'debtSummaryNet': 'الصافي',
        'exportDebtExcludedNote': 'مش محسوب ضمن المصاريف',
        'exportDebtNoticeTitle': 'تنبيه: القسم ده خاص بحركة الديون بس (ليا وعليا)',
        'exportDebtNoticeBody':
            'البيانات دي بتوضح الفلوس اللي سلّفتها أو استلفتها أو سدّدتها أو اتسدّدت لك بس، ومش محسوبة ضمن مصاريف الشهر.',
        'monthMoneySummaryTitle': 'فلوسك الشهر ده',
        'totalBudget': 'الميزانية',
        'spent': 'صرفت',
        'remaining': 'المتبقي',
      };

      // Verify Excel cells
      final excelBytes = ExcelExportService.generate(data: data, labels: labels);
      final excel = Excel.decodeBytes(excelBytes);
      final opsSheet = excel.tables['العمليات']!;

      // Row 2 = expense (category "أكل"), Row 3 = income (category "دخل", desc "إيجار الشقة"), both YYYY-MM-DD
      expect((opsSheet.rows[2][0]?.value as TextCellValue).value.text, equals('2026-08-05'));
      expect((opsSheet.rows[2][3]?.value as TextCellValue).value.text, equals('أكل'));
      expect((opsSheet.rows[3][0]?.value as TextCellValue).value.text, equals('2026-08-06'));
      expect((opsSheet.rows[3][3]?.value as TextCellValue).value.text, equals('دخل'));
      expect((opsSheet.rows[3][4]?.value as TextCellValue).value.text, equals('إيجار الشقة'));

      // Check Debt Movements table in opsSheet has notice title, note, dates (YYYY-MM-DD matching operations), personName "سعيد", types, and amounts
      bool foundNoticeTitle = false;
      bool foundNote = false;
      bool foundRepaidWithPaidAt = false;
      for (final row in opsSheet.rows) {
        final c0 = row.isNotEmpty && row[0]?.value is TextCellValue
            ? (row[0]!.value as TextCellValue).value.text
            : null;
        final c1 = row.length > 1 && row[1]?.value is TextCellValue
            ? (row[1]!.value as TextCellValue).value.text
            : null;
        final c2 = row.length > 2 && row[2]?.value is TextCellValue
            ? (row[2]!.value as TextCellValue).value.text
            : null;
        final c3Val = row.length > 3 ? row[3]?.value : null;
        final c3Num = c3Val is DoubleCellValue
            ? c3Val.value
            : (c3Val is IntCellValue ? c3Val.value.toDouble() : null);

        if (c0 == 'تنبيه: القسم ده خاص بحركة الديون بس (ليا وعليا)') {
          foundNoticeTitle = true;
        }
        if (c0 == 'مش محسوب ضمن المصاريف') foundNote = true;
        if (c0 == '2026-08-19' && c1 == 'سدّدت' && c2 == 'سعيد' && c3Num == -300.0) {
          foundRepaidWithPaidAt = true;
        }
      }
      expect(foundNoticeTitle, isTrue);
      expect(foundNote, isTrue);
      expect(foundRepaidWithPaidAt, isTrue);

      // Verify PDF builds cleanly
      final pdfBytes = await PdfExportService.generate(
        data: data,
        fontRegularBytes: cairoRegularBytes,
        fontBoldBytes: cairoBoldBytes,
        labels: labels,
        isArabic: true,
      );
      expect(pdfBytes, isNotEmpty);
      expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), equals('%PDF-'));
    });

    testWidgets(
      'AddExpectedIncomeScreen shows feedback popup on add and on edit',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_prompted_first_reminder_permission': true,
        });
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final expectedRepo = ExpectedIncomeRepositoryImpl(
          db,
          notificationService: fakeNotif,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const AddExpectedIncomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'إيجار مكتب');
        await tester.enterText(fields.at(1), '5000');
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('تمت إضافة الدخل المتوقع بنجاح'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Now test Edit feedback popup
        final plans = await tester.runAsync(() => expectedRepo.watchAllPlans().first) ??
            const <ExpectedIncomePlan>[];
        expect(plans.length, equals(1));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: AddExpectedIncomeScreen(planToEdit: plans.single),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).at(1), '5500');
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('تم تعديل الدخل المتوقع بنجاح'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      },
    );

    testWidgets(
      'ExpectedIncomeView shows feedback popup on skip and on delete',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        DateTime fixedClock() => DateTime.utc(2026, 6, 15, 10, 0);
        final expectedRepo = ExpectedIncomeRepositoryImpl(
          db,
          notificationService: fakeNotif,
          clock: fixedClock,
        );

        await expectedRepo.addPlan(
          name: 'إيجار جراج',
          amount: 150000,
          frequency: ExpectedIncomeFrequency.monthly,
          firstDueDate: DateTime(2026, 6, 1),
          reminderEnabled: false,
          reminderOffsetDays: 0,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              expectedIncomeClockProvider.overrideWithValue(fixedClock),
              expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
              expenseRepositoryProvider.overrideWithValue(expenseRepo),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: ExpectedIncomeView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open item menu -> tap "تخطّي هذه المرة"
        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تخطّي هذه المرة'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('تم تخطّي الميعاد ده'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Open item menu again (now showing July occurrence) -> tap "حذف" -> confirm
        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حذف'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حذف').last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('تم حذف الدخل المتوقع'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      },
    );
  });
}
