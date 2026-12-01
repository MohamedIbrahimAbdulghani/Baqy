import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:baqy/core/constants/app_colors.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/number_formatter.dart';
import 'package:baqy/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:baqy/features/debts/domain/models/debt_item.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/domain/models/transaction_item.dart';
import 'package:baqy/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:baqy/features/home/domain/utils/month_insights_calculator.dart';
import 'package:baqy/features/home/presentation/controllers/budget_monitor_controller.dart';
import 'package:baqy/features/home/presentation/widgets/budget_ring.dart';
import 'package:baqy/features/home/presentation/widgets/recent_transactions_section.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  int budgetWarningCount = 0;

  @override
  Future<void> rescheduleDebts(List<DebtItem> debts) async {}

  @override
  Future<void> cancelDebtNotification(int debtId) async {}

  @override
  Future<void> showBudgetWarningNotification({
    double? totalBudget,
    double? remainingAmount,
  }) async {
    budgetWarningCount++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
  });

  group('Debts Cash-Flow Remaining, Exclusion & Recent List Tests', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpenseRepositoryImpl expenseRepo;
    late DebtRepositoryImpl debtRepo;
    late GoalRepositoryImpl goalRepo;
    late String currentYm;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expenseRepo = ExpenseRepositoryImpl(db);
      debtRepo = DebtRepositoryImpl(db, fakeNotif);
      goalRepo = GoalRepositoryImpl(db);

      final now = DateTime.now();
      currentYm = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    });

    tearDown(() async {
      await db.close();
    });

    test(
      '1. Budget 10000: lend 2000 -> 8000, received back 2000 -> 10000, borrow 5000 -> 15000, repay 5000 -> 10000; spent & budget never change',
      () async {
        await expenseRepo.setMonthBudget(
          yearMonth: currentYm,
          amount: 10000 * 100,
        );

        var rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.budget, equals(10000 * 100));
        expect(rem.expenses, equals(0));
        expect(rem.income, equals(0));
        expect(rem.remaining, equals(10000 * 100));

        // Lend 2000 ('owed') -> remaining 8000
        final lentDebtId = await debtRepo.addDebt(
          personName: 'كريم',
          direction: 'owed',
          totalAmount: 2000 * 100,
        );
        rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.remaining, equals(8000 * 100));
        expect(rem.expenses, equals(0));
        expect(rem.income, equals(0));
        expect(rem.budget, equals(10000 * 100));

        // Received back 2000 -> remaining 10000
        await debtRepo.recordPayment(
          debtId: lentDebtId,
          amount: 2000 * 100,
          paidAt: DateTime.now(),
        );
        rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.remaining, equals(10000 * 100));
        expect(rem.expenses, equals(0));
        expect(rem.income, equals(0));
        expect(rem.budget, equals(10000 * 100));

        // Borrow 5000 ('owe') -> remaining 15000
        final borrowedDebtId = await debtRepo.addDebt(
          personName: 'أحمد',
          direction: 'owe',
          totalAmount: 5000 * 100,
        );
        rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.remaining, equals(15000 * 100));
        expect(rem.expenses, equals(0));
        expect(rem.income, equals(0));
        expect(rem.budget, equals(10000 * 100));

        // Repay 5000 -> remaining 10000
        await debtRepo.recordPayment(
          debtId: borrowedDebtId,
          amount: 5000 * 100,
          paidAt: DateTime.now(),
        );
        rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.remaining, equals(10000 * 100));
        expect(rem.expenses, equals(0));
        expect(rem.income, equals(0));
        expect(rem.budget, equals(10000 * 100));

        // Category totals and "ديون" category remain completely unaffected
        final catTotals = await expenseRepo.getTotalsPerCategoryPerMonth(
          currentYm,
        );
        expect(catTotals, isEmpty);
      },
    );

    test(
      '2. Debt movements count only in their own month (including just after midnight Cairo time)',
      () async {
        final cairo = tz.getLocation('Africa/Cairo');
        await expenseRepo.setMonthBudget(
          yearMonth: '2026-11',
          amount: 10000 * 100,
        );
        await expenseRepo.setMonthBudget(
          yearMonth: '2026-12',
          amount: 10000 * 100,
        );

        // 00:05 Cairo on Dec 1, 2026 == 22:05 UTC on Nov 30, 2026
        final decCairoJustAfterMidnight = tz.TZDateTime(
          cairo,
          2026,
          12,
          1,
          0,
          5,
        ).toUtc();

        // Insert a debt created just after midnight Cairo time on Dec 1
        final debtId = await db.into(db.debts).insert(
              DebtsCompanion.insert(
                personName: 'عمر',
                direction: 'owe',
                totalAmount: 3000 * 100,
                createdAt: decCairoJustAfterMidnight,
                updatedAt: Value(decCairoJustAfterMidnight),
              ),
            );

        // Insert a payment on Dec 2
        final dec2 = tz.TZDateTime(cairo, 2026, 12, 2, 12, 0).toUtc();
        await db.into(db.debtPayments).insert(
              DebtPaymentsCompanion.insert(
                debtId: debtId,
                amount: 1000 * 100,
                paidAt: dec2,
              ),
            );

        // November must NOT include either movement
        final novRem = await expenseRepo.getRemainingOfMonth('2026-11');
        expect(novRem.remaining, equals(10000 * 100));

        // December must include +3000 borrowed and -1000 repaid = +2000 -> 12000
        final decRem = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(decRem.remaining, equals(12000 * 100));
      },
    );

    test(
      '3. Transactions with source="debt" are excluded from expenses, income, category totals, daily totals, and export',
      () async {
        await expenseRepo.setMonthBudget(
          yearMonth: currentYm,
          amount: 10000 * 100,
        );

        final categories = await expenseRepo.getCategories();
        final foodCat = categories.firstWhere((c) => c.name == 'أكل');
        final debtCatId = await db.into(db.categories).insert(
              CategoriesCompanion.insert(
                name: 'ديون',
                icon: 'debts',
                colorHex: '#C0644B',
                isDefault: const Value(true),
              ),
            );

        // Normal expense: 400 EGP
        await expenseRepo.addTransaction(
          amount: 400 * 100,
          description: 'غدا',
          categoryId: foodCat.id,
          kind: 'expense',
          source: 'text',
          createdAt: DateTime.now(),
        );

        // Normal income: 1000 EGP
        await expenseRepo.addTransaction(
          amount: 1000 * 100,
          description: 'مكافأة',
          categoryId: foodCat.id,
          kind: 'income',
          source: 'text',
          createdAt: DateTime.now(),
        );

        // Manually inserted source='debt' expense & income (should be ignored everywhere)
        await expenseRepo.addTransaction(
          amount: 777 * 100,
          description: 'دين قديم مصروف',
          categoryId: debtCatId,
          kind: 'expense',
          source: 'debt',
          createdAt: DateTime.now(),
        );
        await expenseRepo.addTransaction(
          amount: 888 * 100,
          description: 'دين قديم دخل',
          categoryId: debtCatId,
          kind: 'income',
          source: 'debt',
          createdAt: DateTime.now(),
        );

        final rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.expenses, equals(400 * 100));
        expect(rem.income, equals(1000 * 100));
        expect(rem.remaining, equals(10600 * 100));

        final monthCats = await expenseRepo.getTotalsPerCategoryPerMonth(
          currentYm,
        );
        expect(monthCats.length, equals(1));
        expect(monthCats.first.category.name, equals('أكل'));
        expect(monthCats.first.totalAmount, equals(400 * 100));

        final dayCats = await expenseRepo.getCategoryTotalsForDay(
          DateTime.now(),
        );
        expect(dayCats.length, equals(1));
        expect(dayCats.first.category.name, equals('أكل'));

        final allMonthTxs = await expenseRepo.getAllTransactionsForMonth(
          currentYm,
        );
        expect(allMonthTxs.any((t) => t.source == 'debt'), isFalse);
      },
    );

    test(
      '4. Editing and deleting a debt or payment reverses the effect and watch stream updates immediately',
      () async {
        await expenseRepo.setMonthBudget(
          yearMonth: currentYm,
          amount: 10000 * 100,
        );

        final streamEvents = <int>[];
        final sub = expenseRepo.watchRemainingOfMonth(currentYm).listen((r) {
          streamEvents.add(r.remaining);
        });
        addTearDown(sub.cancel);

        // Borrow 4000 -> 14000
        final debtId = await debtRepo.addDebt(
          personName: 'سامح',
          direction: 'owe',
          totalAmount: 4000 * 100,
        );
        expect(
          (await expenseRepo.getRemainingOfMonth(currentYm)).remaining,
          equals(14000 * 100),
        );

        // Edit debt total to 6000 -> 16000
        await debtRepo.updateDebt(
          id: debtId,
          personName: 'سامح',
          direction: 'owe',
          totalAmount: 6000 * 100,
        );
        expect(
          (await expenseRepo.getRemainingOfMonth(currentYm)).remaining,
          equals(16000 * 100),
        );

        // Repay 2000 -> 14000
        final paymentId = await debtRepo.recordPayment(
          debtId: debtId,
          amount: 2000 * 100,
          paidAt: DateTime.now(),
        );
        expect(
          (await expenseRepo.getRemainingOfMonth(currentYm)).remaining,
          equals(14000 * 100),
        );

        // Edit payment to 1500 -> 14500
        await debtRepo.updatePayment(
          paymentId: paymentId,
          newAmount: 1500 * 100,
        );
        expect(
          (await expenseRepo.getRemainingOfMonth(currentYm)).remaining,
          equals(14500 * 100),
        );

        // Delete payment -> 16000
        await debtRepo.deletePayment(paymentId);
        expect(
          (await expenseRepo.getRemainingOfMonth(currentYm)).remaining,
          equals(16000 * 100),
        );

        // Delete debt -> back to 10000
        await debtRepo.deleteDebt(debtId);
        expect(
          (await expenseRepo.getRemainingOfMonth(currentYm)).remaining,
          equals(10000 * 100),
        );

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(streamEvents, containsAllInOrder([14000 * 100, 16000 * 100, 14000 * 100, 14500 * 100, 16000 * 100, 10000 * 100]));
      },
    );

    test(
      '5. Archived debts still count in remaining',
      () async {
        await expenseRepo.setMonthBudget(
          yearMonth: currentYm,
          amount: 10000 * 100,
        );

        // Create debt of 2000 owed to me and settle it completely (archived = true)
        final debtId = await debtRepo.addDebt(
          personName: 'هاني',
          direction: 'owed',
          totalAmount: 2000 * 100,
        );
        await debtRepo.recordPayment(
          debtId: debtId,
          amount: 2000 * 100,
          paidAt: DateTime.now(),
        );

        final debt = await debtRepo.getDebtById(debtId);
        expect(debt!.archived, isTrue);

        // Also insert an archived debt with no payment (borrowed 1000, archived = true)
        await db.into(db.debts).insert(
              DebtsCompanion.insert(
                personName: 'طارق',
                direction: 'owe',
                totalAmount: 1000 * 100,
                archived: const Value(true),
                createdAt: DateTime.now().toUtc(),
              ),
            );

        final rem = await expenseRepo.getRemainingOfMonth(currentYm);
        // 10000 - 2000 (lent) + 2000 (received back) + 1000 (archived borrowed) = 11000
        expect(rem.remaining, equals(11000 * 100));
      },
    );

    testWidgets(
      '6. Budget warnings use spent not remaining (spend 850 of 1000, then borrow 5000: 80% warning still applies)',
      (tester) async {
        await expenseRepo.setMonthBudget(
          yearMonth: currentYm,
          amount: 1000 * 100,
        );
        final cats = await expenseRepo.getCategories();
        await expenseRepo.addTransaction(
          amount: 850 * 100,
          description: 'مشتريات',
          categoryId: cats.first.id,
          kind: 'expense',
          source: 'text',
          createdAt: DateTime.now(),
        );
        await debtRepo.addDebt(
          personName: 'علي',
          direction: 'owe',
          totalAmount: 5000 * 100,
        );

        final rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.expenses, equals(850 * 100));
        expect(rem.remaining, equals(5150 * 100));

        // 80% warning still applies even though remaining is 5150
        expect(
          BudgetMonitorController.isThresholdReached(
            totalBudget: rem.monthMoney / 100.0,
            remainingAmount: rem.remaining / 100.0,
            spentAmount: rem.expenses / 100.0,
          ),
          isTrue,
        );

        await BudgetMonitorController.evaluateAndNotify(
          totalBudget: rem.monthMoney / 100.0,
          remainingAmount: rem.remaining / 100.0,
          spentAmount: rem.expenses / 100.0,
          currentMonthKey: currentYm,
          userId: 'user_1',
        );
        expect(fakeNotif.budgetWarningCount, equals(1));

        // BudgetRing shows warningRed despite remaining 5150 > 1000
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BudgetRing(
                remainingPiastres: rem.remaining,
                spentPiastres: rem.expenses,
                monthMoneyPiastres: rem.monthMoney,
                onTap: () {},
              ),
            ),
          ),
        );

        final remainingText = tester.widget<Text>(
          find.text(NumberFormatter.formatCurrency(5150)),
        );
        expect(
          remainingText.style?.color,
          equals(BudgetMonitorController.warningRed),
        );
      },
    );

    test(
      '7. Daily allowed average uses the new remaining, while burn rate & percent used stay based on spent/budget only',
      () {
        final now = DateTime(2026, 11, 20); // 30 days in Nov -> 11 remaining days (20..30)

        final withoutDebt = MonthInsightsCalculator.calculate(
          year: 2026,
          month: 11,
          remainingPiastres: 4000 * 100,
          spentPiastres: 6000 * 100,
          monthMoneyPiastres: 10000 * 100,
          prevMonthSpentPiastres: null,
          currMonthName: 'نوفمبر',
          prevMonthName: 'أكتوبر',
          now: now,
        );

        // Borrow 5000 -> remaining becomes 9000, spent stays 6000, budget stays 10000
        final withBorrowedDebt = MonthInsightsCalculator.calculate(
          year: 2026,
          month: 11,
          remainingPiastres: 9000 * 100,
          spentPiastres: 6000 * 100,
          monthMoneyPiastres: 10000 * 100,
          prevMonthSpentPiastres: null,
          currMonthName: 'نوفمبر',
          prevMonthName: 'أكتوبر',
          now: now,
        );

        // Daily average increased from 4000/11=364 to 9000/11=818
        expect(
          withoutDebt.dailyAllowanceText,
          contains(NumberFormatter.formatCurrency(364)),
        );
        expect(
          withBorrowedDebt.dailyAllowanceText,
          contains(NumberFormatter.formatCurrency(818)),
        );

        // Burn rate & percent used remain identical
        expect(
          withBorrowedDebt.burnRateText,
          equals(withoutDebt.burnRateText),
        );
        expect(
          withBorrowedDebt.comparisonText,
          equals(withoutDebt.comparisonText),
        );
      },
    );

    test(
      '8. Recent list shows each debt movement once (no duplicate with source="debt" transaction)',
      () async {
        final t1 = DateTime.now().subtract(const Duration(minutes: 40));
        final t2 = DateTime.now().subtract(const Duration(minutes: 30));
        final t3 = DateTime.now().subtract(const Duration(minutes: 20));
        final t4 = DateTime.now().subtract(const Duration(minutes: 10));

        final debtOwedId = await db.into(db.debts).insert(
              DebtsCompanion.insert(
                personName: 'سارة',
                direction: 'owed',
                totalAmount: 1000 * 100,
                createdAt: t1.toUtc(),
              ),
            );
        await debtRepo.recordPayment(
          debtId: debtOwedId,
          amount: 400 * 100,
          paidAt: t2,
        );

        final debtOweId = await db.into(db.debts).insert(
              DebtsCompanion.insert(
                personName: 'محمد',
                direction: 'owe',
                totalAmount: 2000 * 100,
                createdAt: t3.toUtc(),
              ),
            );
        await debtRepo.recordPayment(
          debtId: debtOweId,
          amount: 500 * 100,
          paidAt: t4,
        );

        final recent = await expenseRepo.getLastTransactionsForMonth(
          currentYm,
          limit: 10,
        );

        // Exactly 4 movements: 2 creations + 2 payments (NOT 6 with linked source='debt' rows)
        expect(recent.length, equals(4));
        expect(recent.map((e) => e.kind).toList(), equals([
          'debt_repaid',
          'debt_borrowed',
          'debt_received',
          'debt_lent',
        ]));
      },
    );

    testWidgets(
      '9. RecentTransactionsSection renders lent/borrowed/repaid/received with +/-, "دين" label, neutral color, tap message, and NO edit/delete or long-press',
      (tester) async {
        final now = DateTime.now().toUtc();
        final items = [
          TransactionItem(
            id: -1000001,
            amount: 2000 * 100,
            description: 'كريم',
            categoryId: -2,
            kind: 'debt_lent',
            source: 'debt',
            createdAt: now,
          ),
          TransactionItem(
            id: -1000002,
            amount: 5000 * 100,
            description: 'أحمد',
            categoryId: -2,
            kind: 'debt_borrowed',
            source: 'debt',
            createdAt: now,
          ),
          TransactionItem(
            id: -2000001,
            amount: 1000 * 100,
            description: 'أحمد',
            categoryId: -2,
            kind: 'debt_repaid',
            source: 'debt',
            createdAt: now,
          ),
          TransactionItem(
            id: -2000002,
            amount: 500 * 100,
            description: 'كريم',
            categoryId: -2,
            kind: 'debt_received',
            source: 'debt',
            createdAt: now,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RecentTransactionsSection(transactions: items),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('سلّفت كريم'), findsOneWidget);
        expect(find.text('استلفت من أحمد'), findsOneWidget);
        expect(find.text('سدّدت لـأحمد'), findsOneWidget);
        expect(find.text('كريم سدّد لك'), findsOneWidget);

        expect(find.text('-${NumberFormatter.formatCurrency(2000)} جنيه'), findsOneWidget);
        expect(find.text('+${NumberFormatter.formatCurrency(5000)} جنيه'), findsOneWidget);
        expect(find.text('-${NumberFormatter.formatCurrency(1000)} جنيه'), findsOneWidget);
        expect(find.text('+${NumberFormatter.formatCurrency(500)} جنيه'), findsOneWidget);

        expect(find.text('دين'), findsNWidgets(4));

        // Neutral color (not expense errorRed)
        final lentAmountText = tester.widget<Text>(
          find.text('-${NumberFormatter.formatCurrency(2000)} جنيه'),
        );
        expect(lentAmountText.style?.color, equals(AppColors.secondaryText));
        expect(lentAmountText.style?.color, isNot(equals(AppColors.errorRed)));

        // No long-press handler on debt rows
        final inkWells = tester.widgetList<InkWell>(find.byType(InkWell)).toList();
        expect(inkWells.length, equals(4));
        for (final iw in inkWells) {
          expect(iw.onLongPress, isNull);
        }

        // Tapping a debt row shows the locked debt message and has no edit/delete
        await tester.tap(find.text('سلّفت كريم'));
        await tester.pumpAndSettle();

        expect(
          find.text('المعاملة دي مسجّلة كدين، لإدارتها روح لصفحة الديون'),
          findsOneWidget,
        );
        expect(find.text('تعديل العملية'), findsNothing);
        expect(find.text('حذف العملية'), findsNothing);
        expect(find.byIcon(Icons.edit_outlined), findsNothing);
        expect(find.byIcon(Icons.delete_outline), findsNothing);
      },
    );

    testWidgets(
      '10. "حوشت" text no longer exists in home card while goal savings still reduce remaining',
      (tester) async {
        await expenseRepo.setMonthBudget(
          yearMonth: currentYm,
          amount: 10000 * 100,
        );
        final goalId = await goalRepo.addGoal(
          name: 'لابتوب',
          targetAmount: 20000 * 100,
        );
        await goalRepo.addGoalSaving(
          goalId: goalId,
          amount: 500 * 100,
          savedAt: DateTime.now(),
        );

        final rem = await expenseRepo.getRemainingOfMonth(currentYm);
        expect(rem.goalSavings, equals(500 * 100));
        expect(rem.remaining, equals(9500 * 100));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BudgetRing(
                remainingPiastres: rem.remaining,
                spentPiastres: rem.expenses,
                monthMoneyPiastres: rem.monthMoney,
                savedPiastres: rem.goalSavings,
                onTap: () {},
              ),
            ),
          ),
        );

        expect(find.text('${NumberFormatter.formatCurrency(0)} جنيه'), findsOneWidget);
        expect(find.textContaining('حوشت'), findsNothing);
        expect(find.textContaining('حوّشت'), findsNothing);
      },
    );
  });
}
