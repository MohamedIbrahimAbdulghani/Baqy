import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/cairo_time_helper.dart';
import 'package:baqy/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:baqy/features/debts/domain/models/debt_item.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/domain/usecases/build_month_export_data_usecase.dart';
import 'package:baqy/features/goals/data/repositories/goal_repository_impl.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  @override
  Future<void> rescheduleDebts(List<DebtItem> debts) async {}

  @override
  Future<void> cancelDebtNotification(int debtId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late tz.Location cairoLoc;
  late AppDatabase db;
  late ExpenseRepositoryImpl expenseRepo;
  late DebtRepositoryImpl debtRepo;
  late GoalRepositoryImpl goalRepo;
  late _FakeNotificationService fakeNotif;

  setUpAll(() {
    tz_data.initializeTimeZones();
    cairoLoc = tz.getLocation('Africa/Cairo');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    fakeNotif = _FakeNotificationService();
    NotificationService.testInstance = fakeNotif;
    expenseRepo = ExpenseRepositoryImpl(db);
    debtRepo = DebtRepositoryImpl(db, fakeNotif);
    goalRepo = GoalRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('CairoTimeHelper DST-aware month range tests', () {
    test('Computes exact UTC bounds for winter, DST-start (April), and DST-end (October) months', () {
      // Winter month: 2026-11 (UTC+2 throughout)
      final (novStart, novEnd) = CairoTimeHelper.monthRangeUtc('2026-11');
      expect(novStart, equals(DateTime.utc(2026, 10, 31, 22, 0)));
      expect(novEnd, equals(DateTime.utc(2026, 11, 30, 22, 0)));

      // DST starts last Friday of April (2026-04-24):
      // April 1 00:00 Cairo (UTC+2) = 2026-03-31 22:00Z
      // May 1 00:00 Cairo (UTC+3)   = 2026-04-30 21:00Z
      final (aprStart, aprEnd) = CairoTimeHelper.monthRangeUtc('2026-04');
      expect(aprStart, equals(DateTime.utc(2026, 3, 31, 22, 0)));
      expect(aprEnd, equals(DateTime.utc(2026, 4, 30, 21, 0)));

      // DST ends last Thursday of October (2026-10-29):
      // Oct 1 00:00 Cairo (UTC+3) = 2026-09-30 21:00Z
      // Nov 1 00:00 Cairo (UTC+2) = 2026-10-31 22:00Z
      final (octStart, octEnd) = CairoTimeHelper.monthRangeUtc('2026-10');
      expect(octStart, equals(DateTime.utc(2026, 9, 30, 21, 0)));
      expect(octEnd, equals(DateTime.utc(2026, 10, 31, 22, 0)));
    });
  });

  group('Repository & Export Cairo Month Boundary Tests', () {
    Future<void> seedBoundaryPair({
      required tz.TZDateTime lastDay2330,
      required tz.TZDateTime firstDay0030,
      required String prevYm,
      required String nextYm,
    }) async {
      await expenseRepo.setMonthBudget(yearMonth: prevYm, amount: 10000 * 100);
      await expenseRepo.setMonthBudget(yearMonth: nextYm, amount: 20000 * 100);

      final cats = await expenseRepo.getCategories();
      final food = cats.firstWhere((c) => c.name == 'أكل');
      final transport = cats.firstWhere((c) => c.name == 'مواصلات');

      final goalId = await goalRepo.addGoal(
        name: 'موبايل',
        targetAmount: 10000 * 100,
      );

      // --- 23:30 Cairo on the last day (belongs to prevYm) ---
      await expenseRepo.addTransaction(
        amount: 300 * 100,
        description: 'عشاء آخر الشهر',
        categoryId: food.id,
        kind: 'expense',
        source: 'text',
        createdAt: lastDay2330.toUtc(),
      );
      await expenseRepo.addTransaction(
        amount: 400 * 100,
        description: 'دخل آخر الشهر',
        categoryId: food.id,
        kind: 'income',
        source: 'text',
        createdAt: lastDay2330.toUtc(),
      );
      await goalRepo.addGoalSaving(
        goalId: goalId,
        amount: 100 * 100,
        savedAt: lastDay2330.toUtc(),
      );
      final prevDebtId = await debtRepo.addDebt(
        personName: 'سعيد',
        direction: 'owe',
        totalAmount: 500 * 100,
      );
      await (db.update(db.debts)..where((d) => d.id.equals(prevDebtId))).write(
        DebtsCompanion(createdAt: Value(lastDay2330.toUtc())),
      );
      await debtRepo.recordPayment(
        debtId: prevDebtId,
        amount: 200 * 100,
        paidAt: lastDay2330.toUtc().add(const Duration(minutes: 5)),
      );

      // --- 00:30 Cairo on the 1st (belongs to nextYm) ---
      await expenseRepo.addTransaction(
        amount: 700 * 100,
        description: 'مواصلات أول الشهر',
        categoryId: transport.id,
        kind: 'expense',
        source: 'text',
        createdAt: firstDay0030.toUtc(),
      );
      await expenseRepo.addTransaction(
        amount: 900 * 100,
        description: 'دخل أول الشهر',
        categoryId: transport.id,
        kind: 'income',
        source: 'text',
        createdAt: firstDay0030.toUtc(),
      );
      await goalRepo.addGoalSaving(
        goalId: goalId,
        amount: 250 * 100,
        savedAt: firstDay0030.toUtc(),
      );
      final nextDebtId = await debtRepo.addDebt(
        personName: 'نادر',
        direction: 'owed',
        totalAmount: 600 * 100,
      );
      await (db.update(db.debts)..where((d) => d.id.equals(nextDebtId))).write(
        DebtsCompanion(createdAt: Value(firstDay0030.toUtc())),
      );
      await debtRepo.recordPayment(
        debtId: nextDebtId,
        amount: 150 * 100,
        paidAt: firstDay0030.toUtc().add(const Duration(minutes: 5)),
      );
    }

    Future<void> verifyMonthSplit({
      required String prevYm,
      required String nextYm,
      required int expectedPrevDay,
      required int expectedNextDay,
    }) async {
      // 1. Remaining & Debts for prevYm:
      // 10000 + 400 (income) - 300 (expense) - 100 (saving) + 500 (borrowed) - 200 (repaid) = 10300
      final prevRem = await expenseRepo.getRemainingOfMonth(prevYm);
      expect(prevRem.expenses, equals(300 * 100));
      expect(prevRem.income, equals(400 * 100));
      expect(prevRem.goalSavings, equals(100 * 100));
      expect(prevRem.debtBorrowed, equals(500 * 100));
      expect(prevRem.debtRepaidByMe, equals(200 * 100));
      expect(prevRem.debtLent, equals(0));
      expect(prevRem.debtReceivedBack, equals(0));
      expect(prevRem.remaining, equals(10300 * 100));

      // 2. Remaining & Debts for nextYm:
      // 20000 + 900 (income) - 700 (expense) - 250 (saving) - 600 (lent) + 150 (received) = 19500
      final nextRem = await expenseRepo.getRemainingOfMonth(nextYm);
      expect(nextRem.expenses, equals(700 * 100));
      expect(nextRem.income, equals(900 * 100));
      expect(nextRem.goalSavings, equals(250 * 100));
      expect(nextRem.debtLent, equals(600 * 100));
      expect(nextRem.debtReceivedBack, equals(150 * 100));
      expect(nextRem.debtBorrowed, equals(0));
      expect(nextRem.debtRepaidByMe, equals(0));
      expect(nextRem.remaining, equals(19500 * 100));

      // 3. Category totals isolation
      final prevCats = await expenseRepo.getTotalsPerCategoryPerMonth(prevYm);
      expect(prevCats.map((c) => c.category.name).toSet(), equals({'أكل', 'تحويش'}));
      expect(
        prevCats.firstWhere((c) => c.category.name == 'أكل').totalAmount,
        equals(300 * 100),
      );
      expect(
        prevCats.firstWhere((c) => c.category.name == 'تحويش').totalAmount,
        equals(100 * 100),
      );

      final nextCats = await expenseRepo.getTotalsPerCategoryPerMonth(nextYm);
      expect(
        nextCats.map((c) => c.category.name).toSet(),
        equals({'مواصلات', 'تحويش'}),
      );
      expect(
        nextCats.firstWhere((c) => c.category.name == 'مواصلات').totalAmount,
        equals(700 * 100),
      );
      expect(
        nextCats.firstWhere((c) => c.category.name == 'تحويش').totalAmount,
        equals(250 * 100),
      );

      // 4. Daily totals & Export isolation
      final prevDays = await expenseRepo.getTransactionsPerDay(prevYm);
      expect(prevDays.length, equals(1));
      expect(prevDays.single.date.day, equals(expectedPrevDay));
      expect(prevDays.single.totalExpenses, equals(300 * 100));

      final nextDays = await expenseRepo.getTransactionsPerDay(nextYm);
      expect(nextDays.length, equals(1));
      expect(nextDays.single.date.day, equals(expectedNextDay));
      expect(nextDays.single.totalExpenses, equals(700 * 100));

      final buildExport = BuildMonthExportDataUseCase(expenseRepo);
      final prevExport = (await buildExport(
        yearMonth: prevYm,
        formatDayName: (_) => 'يوم',
        formatTime: (_) => '23:30',
        typeExpenseLabel: 'مصروف',
        typeIncomeLabel: 'دخل',
        typeSavingLabel: 'تحويش',
        monthTitle: prevYm,
      ))!;
      expect(prevExport.expenses, equals(300 * 100));
      expect(prevExport.debtBorrowed, equals(500 * 100));
      expect(prevExport.debtLent, equals(0));
      expect(prevExport.dailyExpenses.single.dayNumber, equals(expectedPrevDay));

      final nextExport = (await buildExport(
        yearMonth: nextYm,
        formatDayName: (_) => 'يوم',
        formatTime: (_) => '00:30',
        typeExpenseLabel: 'مصروف',
        typeIncomeLabel: 'دخل',
        typeSavingLabel: 'تحويش',
        monthTitle: nextYm,
      ))!;
      expect(nextExport.expenses, equals(700 * 100));
      expect(nextExport.debtLent, equals(600 * 100));
      expect(nextExport.debtBorrowed, equals(0));
      expect(nextExport.dailyExpenses.single.dayNumber, equals(expectedNextDay));
    }

    test('Standard month boundary: 23:30 Cairo on Nov 30 vs 00:30 Cairo on Dec 1', () async {
      await seedBoundaryPair(
        lastDay2330: tz.TZDateTime(cairoLoc, 2026, 11, 30, 23, 30),
        firstDay0030: tz.TZDateTime(cairoLoc, 2026, 12, 1, 0, 30),
        prevYm: '2026-11',
        nextYm: '2026-12',
      );
      await verifyMonthSplit(
        prevYm: '2026-11',
        nextYm: '2026-12',
        expectedPrevDay: 30,
        expectedNextDay: 1,
      );
    });

    test('DST start month (April -> May): 23:30 Cairo Apr 30 (20:30Z) vs 00:30 Cairo May 1 (21:30Z)', () async {
      final apr30 = tz.TZDateTime(cairoLoc, 2026, 4, 30, 23, 30);
      final may01 = tz.TZDateTime(cairoLoc, 2026, 5, 1, 0, 30);
      // Sanity check UTC instants under Egypt DST (UTC+3):
      expect(apr30.toUtc(), equals(DateTime.utc(2026, 4, 30, 20, 30)));
      expect(may01.toUtc(), equals(DateTime.utc(2026, 4, 30, 21, 30)));

      await seedBoundaryPair(
        lastDay2330: apr30,
        firstDay0030: may01,
        prevYm: '2026-04',
        nextYm: '2026-05',
      );
      await verifyMonthSplit(
        prevYm: '2026-04',
        nextYm: '2026-05',
        expectedPrevDay: 30,
        expectedNextDay: 1,
      );
    });

    test('DST end month (October -> November): 23:30 Cairo Oct 31 (21:30Z) vs 00:30 Cairo Nov 1 (22:30Z)', () async {
      final oct31 = tz.TZDateTime(cairoLoc, 2026, 10, 31, 23, 30);
      final nov01 = tz.TZDateTime(cairoLoc, 2026, 11, 1, 0, 30);
      // Sanity check UTC instants after Egypt DST ends on Oct 29 (back to UTC+2):
      expect(oct31.toUtc(), equals(DateTime.utc(2026, 10, 31, 21, 30)));
      expect(nov01.toUtc(), equals(DateTime.utc(2026, 10, 31, 22, 30)));

      await seedBoundaryPair(
        lastDay2330: oct31,
        firstDay0030: nov01,
        prevYm: '2026-10',
        nextYm: '2026-11',
      );
      await verifyMonthSplit(
        prevYm: '2026-10',
        nextYm: '2026-11',
        expectedPrevDay: 31,
        expectedNextDay: 1,
      );
    });
  });
}
