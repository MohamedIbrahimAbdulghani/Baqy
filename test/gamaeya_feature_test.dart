import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:baqy/core/constants/app_colors.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/core/utils/category_icon_helper.dart';
import 'package:baqy/core/utils/number_formatter.dart';
import 'package:baqy/core/utils/reminder_icon_helper.dart';
import 'package:baqy/core/utils/transaction_icon_helper.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/expected_income/data/repositories/expected_income_repository_impl.dart';
import 'package:baqy/features/expected_income/domain/models/expected_income_frequency.dart';
import 'package:baqy/features/expected_income/presentation/providers/expected_income_providers.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/excel_export_service.dart';
import 'package:baqy/features/expenses/data/services/pdf_export_service.dart';
import 'package:baqy/features/expenses/domain/models/month_remaining.dart';
import 'package:baqy/features/expenses/domain/usecases/add_expense_usecase.dart';
import 'package:baqy/features/expenses/domain/usecases/build_month_export_data_usecase.dart';
import 'package:baqy/features/expenses/domain/usecases/get_month_remaining_usecase.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/gamaeya/presentation/utils/gamaeya_format_helper.dart';
import 'package:baqy/features/expenses/presentation/screens/add_expense_screen.dart';
import 'package:baqy/features/expenses/presentation/widgets/transaction_actions_sheet.dart';
import 'package:baqy/features/home/domain/utils/month_insights_calculator.dart';
import 'package:baqy/features/home/presentation/controllers/budget_monitor_controller.dart';
import 'package:baqy/features/home/presentation/widgets/recent_transactions_section.dart';
import 'package:baqy/features/gamaeya/data/repositories/gamaeya_repository_impl.dart';
import 'package:baqy/features/gamaeya/domain/exceptions/gamaeya_exceptions.dart';
import 'package:baqy/features/gamaeya/domain/models/gamaeya_item.dart';
import 'package:baqy/features/gamaeya/domain/models/gamaeya_payment_item.dart';
import 'package:baqy/features/gamaeya/domain/utils/gamaeya_notification_calculator.dart';
import 'package:baqy/features/gamaeya/presentation/providers/gamaeya_providers.dart';
import 'package:baqy/features/gamaeya/presentation/screens/add_gamaeya_screen.dart';
import 'package:baqy/features/gamaeya/presentation/screens/gamaeya_details_screen.dart';
import 'package:baqy/features/gamaeya/presentation/screens/gamaeya_list_screen.dart';
import 'package:baqy/features/gamaeya/presentation/widgets/gamaeya_view.dart';
import 'package:baqy/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:baqy/features/reminders/presentation/providers/reminder_providers.dart';
import 'package:baqy/features/settings/presentation/screens/settings_screen.dart';
import 'package:baqy/features/shell/presentation/screens/appointments_tab.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'helpers/firebase_test_overrides.dart';

class _FakeGamaeyaNotificationService extends NotificationService {
  _FakeGamaeyaNotificationService() : super.test();

  int rescheduleCalls = 0;
  List<GamaeyaItem> lastGamaeyas = const [];
  final List<int> cancelledIds = [];

  @override
  Future<void> rescheduleGamaeyas(List<GamaeyaItem> gamaeyas) async {
    rescheduleCalls++;
    lastGamaeyas = List.from(gamaeyas);
  }

  @override
  Future<void> cancelGamaeyaNotification(int gamaeyaId) async {
    cancelledIds.add(gamaeyaId);
  }

  int budgetWarningCount = 0;
  double? lastWarningBudget;
  double? lastWarningRemaining;

  @override
  Future<void> showBudgetWarningNotification({
    double? totalBudget,
    double? remainingAmount,
  }) async {
    budgetWarningCount++;
    lastWarningBudget = totalBudget;
    lastWarningRemaining = remainingAmount;
  }
}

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

Widget _buildTestApp({
  required Widget child,
  required ProviderContainer container,
}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
  });

  group('Gamaeya Repository & Business Logic', () {
    late AppDatabase db;
    late GamaeyaRepositoryImpl gamaeyaRepo;
    late ExpenseRepositoryImpl expenseRepo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      gamaeyaRepo = GamaeyaRepositoryImpl(db);
      expenseRepo = ExpenseRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      '1. Paying an installment creates one expense with category "جمعيات", exact description, and one linked payment row',
      () async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الشغل',
          monthlyAmount: 1000,
          totalMonths: 10,
          payoutTurn: 4,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 10000,
        );

        final paymentId = await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5, 12, 0),
        );

        final payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.length, equals(1));
        expect(payments.first.id, equals(paymentId));
        expect(payments.first.monthNumber, equals(1));
        expect(payments.first.transactionId, isNotNull);

        final txs = await db.select(db.transactions).get();
        expect(txs.length, equals(1));
        final tx = txs.first;
        expect(tx.id, equals(payments.first.transactionId));
        expect(tx.kind, equals('expense'));
        expect(tx.amount, equals(100000)); // 1000 EGP in piastres
        expect(tx.description, equals('قسط جمعية جمعية الشغل – شهر 1 من 10'));

        final cat = await (db.select(
          db.categories,
        )..where((c) => c.id.equals(tx.categoryId))).getSingle();
        expect(cat.name, equals('جمعيات'));
      },
    );

    test(
      '2. Paying the same month twice fails safely and creates no duplicate',
      () async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية العيلة',
          monthlyAmount: 500,
          totalMonths: 6,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 3000,
        );

        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 2),
        );

        await expectLater(
          () => gamaeyaRepo.payInstallment(
            gamaeyaId: gamaeyaId,
            monthNumber: 1,
            paidAt: DateTime.utc(2026, 12, 3),
          ),
          throwsA(isA<DuplicateGamaeyaPaymentException>()),
        );

        final payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.length, equals(1));

        final txs = await db.select(db.transactions).get();
        expect(txs.length, equals(1));
      },
    );

    test(
      '3. Remaining budget decreases by the installment; after payout it increases by payout amount (and payout is one-time only)',
      () async {
        final now = DateTime.now();
        final yearMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        await expenseRepo.setMonthBudget(
          yearMonth: yearMonth,
          amount: 1000000,
        ); // 10,000 EGP

        final initialRemaining = await expenseRepo.getRemainingOfMonth(
          yearMonth,
        );
        expect(initialRemaining.remaining, equals(1000000));

        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الصحاب',
          monthlyAmount: 1500,
          totalMonths: 6,
          payoutTurn: 1,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 9000,
        );

        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: now,
        );

        final afterInstallment = await expenseRepo.getRemainingOfMonth(
          yearMonth,
        );
        // 10,000 - 1,500 = 8,500 EGP
        expect(afterInstallment.remaining, equals(850000));
        expect(afterInstallment.expenses, equals(150000));

        await gamaeyaRepo.receivePayout(gamaeyaId: gamaeyaId, receivedAt: now);

        final afterPayout = await expenseRepo.getRemainingOfMonth(yearMonth);
        // 8,500 + 9,000 = 17,500 EGP
        expect(afterPayout.remaining, equals(1750000));
        expect(afterPayout.income, equals(900000));

        final incomeTxs = await (db.select(
          db.transactions,
        )..where((t) => t.kind.equals('income'))).get();
        expect(incomeTxs.length, equals(1));
        expect(incomeTxs.first.description, equals('قبض جمعية جمعية الصحاب'));
        expect(incomeTxs.first.amount, equals(900000));

        // Second payout attempt is rejected
        await expectLater(
          () =>
              gamaeyaRepo.receivePayout(gamaeyaId: gamaeyaId, receivedAt: now),
          throwsA(isA<GamaeyaPayoutAlreadyReceivedException>()),
        );
      },
    );

    test(
      '4. Remaining/paid counts, completed status, and payout month (including year rollover & day-31 edge case) are computed correctly',
      () async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية السنة',
          monthlyAmount: 2000,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 1, 31),
          payoutAmount: 6000,
        );

        var item = await gamaeyaRepo.getGamaeyaById(gamaeyaId);
        expect(item, isNotNull);
        expect(item!.paidCount, equals(0));
        expect(item.remainingMonths, equals(3));
        expect(item.remainingToPay, equals(6000));
        expect(item.isCompleted, isFalse);
        // Jan 31 + (2 - 1) months => February 2026 (no March overflow)
        expect(item.payoutMonthYear, equals((year: 2026, month: 2)));

        // Cross-year turn (3rd month of Dec 2026 => Feb 2027)
        final crossYearId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الشتا',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 5000,
        );
        final crossItem = await gamaeyaRepo.getGamaeyaById(crossYearId);
        expect(crossItem!.payoutMonthYear, equals((year: 2027, month: 2)));

        // Pay 2 of 3 installments across their scheduled calendar months
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 1, 31),
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 2,
          paidAt: DateTime.utc(2026, 2, 15),
        );

        item = await gamaeyaRepo.getGamaeyaById(gamaeyaId);
        expect(item!.paidCount, equals(2));
        expect(item.remainingMonths, equals(1));
        expect(item.remainingToPay, equals(2000));
        expect(item.isCompleted, isFalse);

        // Pay 3rd installment => completed
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 3,
          paidAt: DateTime.utc(2026, 3, 15),
        );
        item = await gamaeyaRepo.getGamaeyaById(gamaeyaId);
        expect(item!.paidCount, equals(3));
        expect(item.remainingMonths, equals(0));
        expect(item.remainingToPay, equals(0));
        expect(item.isCompleted, isTrue);
      },
    );

    test(
      '5. Delete is blocked when payments exist; delete with zero payments removes only gamaeya and keeps transactions',
      () async {
        // Case A: Has at least 1 payment -> cannot be deleted
        final paidGamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية مدفوعة',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: paidGamaeyaId,
          monthNumber: 1,
        );

        await expectLater(
          () => gamaeyaRepo.deleteGamaeya(paidGamaeyaId),
          throwsA(isA<GamaeyaCannotDeleteWithPaymentsException>()),
        );
        expect(await gamaeyaRepo.getGamaeyaById(paidGamaeyaId), isNotNull);

        // Case B: Zero payments -> deletes gamaeya, keeps existing transactions
        final zeroPaymentsId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية فاضية',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 2000,
        );

        final txCountBefore = (await db.select(db.transactions).get()).length;
        await gamaeyaRepo.deleteGamaeya(zeroPaymentsId);

        expect(await gamaeyaRepo.getGamaeyaById(zeroPaymentsId), isNull);
        final txCountAfter = (await db.select(db.transactions).get()).length;
        expect(txCountAfter, equals(txCountBefore));
      },
    );
  });

  group('Gamaeya UI & Rules A/B Widget Tests', () {
    late AppDatabase db;
    late GamaeyaRepositoryImpl gamaeyaRepo;
    late ExpenseRepositoryImpl expenseRepo;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      gamaeyaRepo = GamaeyaRepositoryImpl(db);
      expenseRepo = ExpenseRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'AddGamaeyaScreen auto-defaults payoutAmount to monthly x months until manually edited',
      (tester) async {
        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        await tester.pumpWidget(
          _buildTestApp(container: container, child: const AddGamaeyaScreen()),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        // Order: 0=name, 1=monthly, 2=totalMonths, 3=payoutTurn, 4=payoutAmount
        await tester.enterText(fields.at(1), '1000');
        await tester.enterText(fields.at(2), '10');
        await tester.pump();

        var payoutField = tester.widget<TextField>(fields.at(4));
        expect(payoutField.controller?.text, equals('10,000'));

        // Manually edit payout amount
        await tester.enterText(fields.at(4), '9500');
        await tester.pump();

        // Changing totalMonths should no longer overwrite payout amount
        await tester.enterText(fields.at(2), '12');
        await tester.pump();

        payoutField = tester.widget<TextField>(fields.at(4));
        expect(payoutField.controller?.text, equals('9,500'));

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'Rule A: Tapping "دفعت القسط" shows exact Arabic confirmation dialog and saves only after confirmation',
      (tester) async {
        final now = DateTime.now();
        final ym = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await expenseRepo.setMonthBudget(
          yearMonth: ym,
          amount: 1000000, // 10,000 EGP
        );
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية البيت',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 3000,
        );

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        // Tap "دفعت القسط"
        await tester.tap(find.text('دفعت القسط'));
        await tester.pumpAndSettle();

        // Verify exact confirmation message
        expect(
          find.text(
            'تسجيل قسط شهر ١ بمبلغ ١,٠٠٠ جنيه؟ مش هتقدر تعدّله أو تمسحه بعد كده.',
          ),
          findsOneWidget,
        );

        // Cancel first -> nothing saved
        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
        expect(
          (await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId)).length,
          equals(0),
        );

        // Tap again and confirm
        await tester.tap(find.text('دفعت القسط'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تأكيد'));
        await tester.pumpAndSettle();

        // Wait for ActionFeedbackDialog timer
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        final payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.length, equals(1));
        expect(payments.first.monthNumber, equals(1));

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'Rule B: Gamaeya details screen has no edit/delete icon buttons, shows red "إلغاء الجمعية", and fully paid gamaeya stays in list marked "مكتملة"',
      (tester) async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية مكتملة',
          monthlyAmount: 500,
          totalMonths: 2,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 10, 1),
          payoutAmount: 1000,
        );

        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 10, 5),
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 2,
          paidAt: DateTime.utc(2026, 11, 5),
        );

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );

        // Check Details screen: no edit button, no delete icon button, shows "إلغاء الجمعية"
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.edit_outlined), findsNothing);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
        expect(find.text('إلغاء الجمعية'), findsOneWidget);

        // Check List screen: fully paid gamaeya stays in list marked "مكتملة"
        await tester.pumpWidget(
          _buildTestApp(container: container, child: const GamaeyaListScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('جمعية مكتملة'), findsOneWidget);
        expect(find.text('مكتملة'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  });

  group('Gamaeya Expense Linking, Validation & Lock Rules', () {
    late AppDatabase db;
    late GamaeyaRepositoryImpl gamaeyaRepo;
    late ExpenseRepositoryImpl expenseRepo;
    late AddExpenseUseCase addExpenseUseCase;

    Future<int> getGamaeyaCategoryId() async {
      final cat = await expenseRepo.getCategoryByName('جمعيات');
      return cat!.id;
    }

    Future<int> getFoodCategoryId() async {
      final cat = await expenseRepo.getCategoryByName('أكل');
      return cat!.id;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      setUpFirebaseTestEnvironment();
      db = AppDatabase(NativeDatabase.memory());
      gamaeyaRepo = GamaeyaRepositoryImpl(db);
      expenseRepo = ExpenseRepositoryImpl(db);
      addExpenseUseCase = AddExpenseUseCase(expenseRepo, gamaeyaRepo);
    });

    tearDown(() async {
      tearDownFirebaseTestEnvironment();
      await db.close();
    });

    test(
      '6. One gamaeya (5000): manual expense of 5000 with category "جمعيات" creates payment row for month 1, then month 2',
      () async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية البيت',
          monthlyAmount: 5000,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 20000,
        );
        final catId = await getGamaeyaCategoryId();

        final txId1 = await addExpenseUseCase(
          amountInPiastres: 500000,
          description: 'جمعيات',
          categoryId: catId,
          createdAt: DateTime.utc(2026, 12, 5),
        );
        var payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.length, equals(1));
        expect(payments.first.monthNumber, equals(1));
        expect(payments.first.transactionId, equals(txId1));

        final txId2 = await addExpenseUseCase(
          amountInPiastres: 500000,
          description: 'جمعيات',
          categoryId: catId,
          createdAt: DateTime.utc(2027, 1, 5),
        );
        payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.length, equals(2));
        expect(payments[0].monthNumber, equals(1));
        expect(payments[1].monthNumber, equals(2));
        expect(payments[1].transactionId, equals(txId2));
      },
    );

    test(
      '7. Expenses of 3000 and 10000 are rejected with reason and correct amount 5000, nothing written',
      () async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الشغل',
          monthlyAmount: 5000,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 20000,
        );
        final catId = await getGamaeyaCategoryId();

        for (final wrongPiastres in [300000, 1000000]) {
          await expectLater(
            () => addExpenseUseCase(
              amountInPiastres: wrongPiastres,
              description: 'جمعيات',
              categoryId: catId,
            ),
            throwsA(
              isA<GamaeyaAmountMismatchException>().having(
                (e) => e.message,
                'message',
                contains('5000'),
              ),
            ),
          );
        }

        expect((await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId)).length, 0);
        expect((await db.select(db.transactions).get()).length, 0);
      },
    );

    test(
      '8. No gamaeyas, and all gamaeyas fully paid: rejected with "مفيش جمعيات متاحة", nothing written',
      () async {
        final catId = await getGamaeyaCategoryId();

        // Case A: No gamaeyas exist
        await expectLater(
          () => addExpenseUseCase(
            amountInPiastres: 500000,
            description: 'جمعيات',
            categoryId: catId,
          ),
          throwsA(
            isA<NoAvailableGamaeyaException>().having(
              (e) => e.message,
              'message',
              'مفيش جمعيات متاحة',
            ),
          ),
        );
        expect((await db.select(db.transactions).get()).length, 0);

        // Case B: One gamaeya, fully paid (1 of 1)
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية قصيرة',
          monthlyAmount: 5000,
          totalMonths: 1,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 5000,
        );
        await gamaeyaRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);

        final txCountBefore = (await db.select(db.transactions).get()).length;
        await expectLater(
          () => addExpenseUseCase(
            amountInPiastres: 500000,
            description: 'جمعيات',
            categoryId: catId,
          ),
          throwsA(
            isA<NoAvailableGamaeyaException>().having(
              (e) => e.message,
              'message',
              'مفيش جمعيات متاحة',
            ),
          ),
        );
        expect((await db.select(db.transactions).get()).length, txCountBefore);
        expect((await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId)).length, 1);
      },
    );

    test(
      '9. Two available gamaeyas: no choice is blocked; with choice links to chosen one and checks its amount',
      () async {
        final g1 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية أولى',
          monthlyAmount: 2000,
          totalMonths: 5,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 10000,
        );
        final g2 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية تانية',
          monthlyAmount: 5000,
          totalMonths: 5,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 25000,
        );
        final catId = await getGamaeyaCategoryId();

        // No choice -> blocked, nothing written
        await expectLater(
          () => addExpenseUseCase(
            amountInPiastres: 500000,
            description: 'جمعيات',
            categoryId: catId,
          ),
          throwsA(isA<GamaeyaSelectionRequiredException>()),
        );
        expect((await db.select(db.transactions).get()).length, 0);

        // Wrong amount for chosen g2 (sending 2000 instead of 5000) -> blocked
        await expectLater(
          () => addExpenseUseCase(
            amountInPiastres: 200000,
            description: 'جمعيات',
            categoryId: catId,
            gamaeyaId: g2,
          ),
          throwsA(
            isA<GamaeyaAmountMismatchException>().having(
              (e) => e.message,
              'message',
              contains('5000'),
            ),
          ),
        );
        expect((await db.select(db.transactions).get()).length, 0);

        // Exact amount for chosen g2 -> linked to g2, g1 untouched
        final txId = await addExpenseUseCase(
          amountInPiastres: 500000,
          description: 'جمعيات',
          categoryId: catId,
          gamaeyaId: g2,
        );
        final g1Payments = await gamaeyaRepo.getPaymentsForGamaeya(g1);
        final g2Payments = await gamaeyaRepo.getPaymentsForGamaeya(g2);
        expect(g1Payments.length, equals(0));
        expect(g2Payments.length, equals(1));
        expect(g2Payments.first.transactionId, equals(txId));
      },
    );

    test(
      '10. Linked expense cannot be edited or deleted through ExpenseRepository (data unchanged)',
      () async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية مقفولة',
          monthlyAmount: 5000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 15000,
        );
        final gamaeyaCatId = await getGamaeyaCategoryId();
        final foodCatId = await getFoodCategoryId();

        final txId = await addExpenseUseCase(
          amountInPiastres: 500000,
          description: 'جمعيات',
          categoryId: gamaeyaCatId,
        );

        await expectLater(
          () => expenseRepo.updateTransaction(
            id: txId,
            amount: 100000,
            description: 'تعديل',
            categoryId: foodCatId,
          ),
          throwsA(
            isA<GamaeyaLockedExpenseException>().having(
              (e) => e.message,
              'message',
              'قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح',
            ),
          ),
        );

        await expectLater(
          () => expenseRepo.deleteTransaction(txId),
          throwsA(
            isA<GamaeyaLockedExpenseException>().having(
              (e) => e.message,
              'message',
              'قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح',
            ),
          ),
        );

        // Verify data unchanged
        final tx = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals(txId))).getSingle();
        expect(tx.amount, equals(500000));
        expect(tx.categoryId, equals(gamaeyaCatId));
        expect((await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId)).length, 1);

        // Verify TransactionItem.isGamaeyaLinked / isLockedFromExpenses is true
        final now = DateTime.now();
        final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        final recent = await expenseRepo.getLastTransactionsForMonth(ym);
        final linkedItem = recent.firstWhere((t) => t.id == txId);
        expect(linkedItem.isGamaeyaLinked, isTrue);
        expect(linkedItem.isLockedFromExpenses, isTrue);
      },
    );

    test(
      '11. clearAllData and backup/restore still work with linked expenses present',
      () async {
        final remote = _InMemoryBackupRemoteDataSource();
        final backupRepo = BackupRepositoryImpl(remote);

        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الباكاب',
          monthlyAmount: 5000,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 20000,
        );
        final catId = await getGamaeyaCategoryId();
        final txId = await addExpenseUseCase(
          amountInPiastres: 500000,
          description: 'جمعيات',
          categoryId: catId,
        );

        // Upload backup from db
        await backupRepo.uploadBackup(uid: 'u1', db: db);

        // Restore into a fresh DB
        final targetDb = AppDatabase(NativeDatabase.memory());
        await backupRepo.restoreBackup(uid: 'u1', db: targetDb);
        final restoredGamaeyas = await targetDb.select(targetDb.gamaeyas).get();
        final restoredPayments = await targetDb
            .select(targetDb.gamaeyaPayments)
            .get();
        final restoredTxs = await targetDb.select(targetDb.transactions).get();
        expect(restoredGamaeyas.length, equals(1));
        expect(restoredPayments.length, equals(1));
        expect(restoredPayments.first.gamaeyaId, equals(gamaeyaId));
        expect(restoredPayments.first.transactionId, equals(txId));
        expect(restoredTxs.length, equals(1));
        await targetDb.close();

        // clearAllData on db works without being blocked by the lock
        await db.clearAllData();
        expect((await db.select(db.gamaeyas).get()), isEmpty);
        expect((await db.select(db.gamaeyaPayments).get()), isEmpty);
        expect((await db.select(db.transactions).get()), isEmpty);
      },
    );

    test(
      '12. Existing expense cannot be changed into category "جمعيات"; old unlinked "جمعيات" expense stays editable',
      () async {
        final foodCatId = await getFoodCategoryId();
        final gamaeyaCatId = await getGamaeyaCategoryId();

        final normalTxId = await addExpenseUseCase(
          amountInPiastres: 10000,
          description: 'غدا',
          categoryId: foodCatId,
        );

        await expectLater(
          () => expenseRepo.updateTransaction(
            id: normalTxId,
            amount: 10000,
            description: 'غدا',
            categoryId: gamaeyaCatId,
          ),
          throwsArgumentError,
        );

        // Unchanged category stays foodCatId
        final normalTx = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals(normalTxId))).getSingle();
        expect(normalTx.categoryId, equals(foodCatId));

        // Old unlinked expense with category "جمعيات" (no GamaeyaPayments row) stays editable
        final oldUnlinkedId = await db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                amount: 20000,
                description: 'جمعية قديمة',
                categoryId: gamaeyaCatId,
                kind: 'expense',
                source: 'text',
                createdAt: DateTime.now().toUtc(),
              ),
            );
        await expenseRepo.updateTransaction(
          id: oldUnlinkedId,
          amount: 25000,
          description: 'جمعية قديمة معدلة',
          categoryId: gamaeyaCatId,
        );
        final updated = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals(oldUnlinkedId))).getSingle();
        expect(updated.amount, equals(25000));
        expect(updated.description, equals('جمعية قديمة معدلة'));
      },
    );

    test(
      '13. Button path and manual path give the same result; budget 10000 minus installment 5000 gives remaining 5000',
      () async {
        final now = DateTime.now();
        final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        await expenseRepo.setMonthBudget(
          yearMonth: ym,
          amount: 1000000,
        ); // 10,000 EGP

        final g1 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الزرار',
          monthlyAmount: 5000,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 15000,
        );
        final gamaeyaCatId = await getGamaeyaCategoryId();

        // Manual path -> month 1 + remaining drops from 10,000 to 5,000
        final manualTxId = await addExpenseUseCase(
          amountInPiastres: 500000,
          description: 'جمعيات',
          categoryId: gamaeyaCatId,
          createdAt: now,
        );
        final remAfterManual = await expenseRepo.getRemainingOfMonth(ym);
        expect(remAfterManual.remaining, equals(500000)); // 5,000 EGP

        // Button path -> month 2 (in next calendar month)
        final nextMonthPaidAt = DateTime.utc(
          now.month == 12 ? now.year + 1 : now.year,
          now.month == 12 ? 1 : now.month + 1,
          5,
        );
        final buttonPaymentId = await gamaeyaRepo.payInstallment(
          gamaeyaId: g1,
          monthNumber: 2,
          paidAt: nextMonthPaidAt,
        );

        final payments = await gamaeyaRepo.getPaymentsForGamaeya(g1);
        expect(payments.length, equals(2));
        expect(payments[0].monthNumber, equals(1));
        expect(payments[0].transactionId, equals(manualTxId));
        expect(payments[1].monthNumber, equals(2));
        expect(payments[1].id, equals(buttonPaymentId));

        final tx1 = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals(payments[0].transactionId!))).getSingle();
        final tx2 = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals(payments[1].transactionId!))).getSingle();
        expect(tx1.categoryId, equals(tx2.categoryId));
        expect(tx1.amount, equals(tx2.amount));
        expect(tx1.kind, equals(tx2.kind));
        expect(tx1.source, equals(tx2.source));
        expect(tx1.description, equals('قسط جمعية جمعية الزرار – شهر 1 من 3'));
        expect(tx2.description, equals('قسط جمعية جمعية الزرار – شهر 2 من 3'));
      },
    );

    testWidgets(
      '14. AddExpenseScreen UI enforces gamaeya dropdown, exact amount, confirmation dialog, and locks edit/delete sheet',
      (tester) async {
        final nowInit = DateTime.now();
        final ymInit = ArabicDateHelper.formatYearMonthKey(
          nowInit.year,
          nowInit.month,
        );
        await expenseRepo.setMonthBudget(
          yearMonth: ymInit,
          amount: 1000000, // 10,000 EGP
        );
        await gamaeyaRepo.addGamaeya(
          name: 'جمعية أولى',
          monthlyAmount: 2000,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 8000,
        );
        final g2 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية تانية',
          monthlyAmount: 5000,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 20000,
        );

        final container = ProviderContainer(
          overrides: [
            ...firebaseTestOverrides(db: db),
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(expenseRepo),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Navigator(
                onGenerateRoute: (_) =>
                    MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Select "جمعيات" category chip (scroll into view first since it's at the end of the Wrap)
        await tester.ensureVisible(find.text('جمعيات'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('جمعيات'));
        await tester.pumpAndSettle();

        // Dropdown appears because 2 gamaeyas are available
        await tester.ensureVisible(find.text('اختر الجمعية'));
        expect(find.text('اختر الجمعية'), findsOneWidget);

        // Enter 5000 without selecting a gamaeya -> blocked
        await tester.enterText(find.byType(TextField).at(1), '5000');
        await tester.tap(find.text('حفظ'));
        await tester.pumpAndSettle();
        expect(find.text('من فضلك اختر الجمعية'), findsOneWidget);

        // Select "جمعية تانية"
        await tester.tap(find.byType(DropdownButtonFormField<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('جمعية تانية').last);
        await tester.pumpAndSettle();

        // Tap Save -> confirmation dialog appears with lock warning
        await tester.tap(find.text('حفظ'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('مش هتقدر تعدّله أو تمسحه بعد كده'),
          findsOneWidget,
        );

        // Confirm -> saves expense and payment row
        await tester.tap(find.text('تأكيد'));
        await tester.pumpAndSettle();

        final g2Payments = await gamaeyaRepo.getPaymentsForGamaeya(g2);
        expect(g2Payments.length, equals(1));

        // Verify locked TransactionItem opens locked sheet with no edit/delete options
        final now = DateTime.now();
        final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        final recent = await expenseRepo.getLastTransactionsForMonth(ym);
        final linkedItem = recent.first;
        expect(linkedItem.isGamaeyaLinked, isTrue);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => TransactionActionsHelper.showEditSheet(
                      context: context,
                      ref: ref,
                      transaction: linkedItem,
                    ),
                    child: const Text('فتح'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('فتح'));
        await tester.pumpAndSettle();

        expect(
          find.text('قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح'),
          findsOneWidget,
        );
        expect(find.text('تعديل العملية'), findsNothing);
        expect(find.text('حذف العملية'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '15. EditTransactionSheet excludes "جمعيات" for normal expenses',
      (tester) async {
        final foodCatId = await getFoodCategoryId();
        final normalTxId = await addExpenseUseCase(
          amountInPiastres: 10000,
          description: 'فطار',
          categoryId: foodCatId,
        );
        final now = DateTime.now();
        final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        final recent = await expenseRepo.getLastTransactionsForMonth(ym);
        final normalItem = recent.firstWhere((t) => t.id == normalTxId);

        final container = ProviderContainer(
          overrides: [
            ...firebaseTestOverrides(db: db),
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(expenseRepo),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => TransactionActionsHelper.showEditSheet(
                      context: context,
                      ref: ref,
                      transaction: normalItem,
                    ),
                    child: const Text('تعديل'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('تعديل'));
        await tester.pumpAndSettle();

        // Open category dropdown inside edit sheet
        await tester.tap(find.byType(DropdownButtonFormField<int>));
        await tester.pumpAndSettle();

        expect(find.text('جمعيات'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '16. Cannot pay future installment before its month starts; succeeds once month starts',
      () async {
        DateTime month1Clock() => DateTime.utc(2026, 12, 10);
        final clockedRepo = GamaeyaRepositoryImpl(db, clock: month1Clock);

        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية الشهر الواحد',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );

        // Month 1 succeeds in December 2026
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);

        // Trying to pay month 2 (Jan 2027) in December 2026 is rejected because month 2 has not started yet
        await expectLater(
          () =>
              clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );

        final gamaeyaCatId = await getGamaeyaCategoryId();
        final clockedAddExpense = AddExpenseUseCase(expenseRepo, clockedRepo);
        await expectLater(
          () => clockedAddExpense(
            amountInPiastres: 100000,
            description: 'جمعيات',
            categoryId: gamaeyaCatId,
          ),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );

        // Also if startDate is next month (Jan 2027), paying month 1 in Dec 2026 is rejected
        final futureId = await clockedRepo.addGamaeya(
          name: 'جمعية شهر جاي',
          monthlyAmount: 500,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2027, 1, 1),
          payoutAmount: 1500,
        );
        await expectLater(
          () => clockedRepo.payInstallment(gamaeyaId: futureId, monthNumber: 1),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );
        await expectLater(
          () => clockedAddExpense(
            amountInPiastres: 50000,
            description: 'جمعيات',
            categoryId: gamaeyaCatId,
            gamaeyaId: futureId,
          ),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );

        // When clock advances to January 2027, month 2 becomes due and succeeds
        final month2Repo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2027, 1, 2),
        );
        final p2 = await month2Repo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 2,
        );
        expect(p2, greaterThan(0));
      },
    );

    test(
      '17. Cannot receive payout before payoutTurn month arrives; enabled once turn month starts',
      () async {
        final decRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 12, 15),
        );
        final gamaeyaId = await decRepo.addGamaeya(
          name: 'جمعية الدور التالت',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 3, // Dec 2026 (1), Jan 2027 (2), Feb 2027 (3)
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 5000,
        );

        // Dec 2026 -> blocked
        await expectLater(
          () => decRepo.receivePayout(gamaeyaId: gamaeyaId),
          throwsA(isA<GamaeyaPayoutNotDueYetException>()),
        );

        // Jan 2027 (turn 2) -> still blocked
        final janRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2027, 1, 15),
        );
        await expectLater(
          () => janRepo.receivePayout(gamaeyaId: gamaeyaId),
          throwsA(isA<GamaeyaPayoutNotDueYetException>()),
        );

        // Feb 2027 (turn 3) -> succeeds once due installments (1..3) are paid
        final febRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2027, 2, 1),
        );
        await febRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await febRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2);
        await febRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 3);
        final payoutTxId = await febRepo.receivePayout(gamaeyaId: gamaeyaId);
        expect(payoutTxId, greaterThan(0));
      },
    );

    testWidgets(
      '18. GamaeyaDetailsScreen disables pay & payout buttons outside due months and enables them when clock reaches the month',
      (tester) async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية المواعيد',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 2, // Dec 2026 = 1, Jan 2027 = 2
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );

        // Pay month 1 in Dec 2026
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5),
        );

        // Still Dec 2026: both pay month 2 and payout (turn 2 = Jan 2027) must be disabled
        final decContainer = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 20),
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: decContainer,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final payFinderDec = find.ancestor(
          of: find.text('دفعت القسط'),
          matching: find.byType(ElevatedButton),
        );
        expect(payFinderDec, findsOneWidget);
        expect(tester.widget<ElevatedButton>(payFinderDec).onPressed, isNull);
        expect(find.text('يتفعل في شهر يناير ٢٠٢٧'), findsNWidgets(2));

        final payoutFinderDec = find.ancestor(
          of: find.text('قبضت الجمعية'),
          matching: find.byType(OutlinedButton),
        );
        expect(payoutFinderDec, findsOneWidget);
        expect(
          tester.widget<OutlinedButton>(payoutFinderDec).onPressed,
          isNull,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        decContainer.dispose();
        await tester.pump(const Duration(milliseconds: 50));

        // Now clock is Jan 2027: both pay month 2 AND payout (turn 2) are enabled!
        final janContainer = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(
              () => DateTime.utc(2027, 1, 2),
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: janContainer,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final payFinderJan = find.ancestor(
          of: find.text('دفعت القسط'),
          matching: find.byType(ElevatedButton),
        );
        expect(
          tester.widget<ElevatedButton>(payFinderJan).onPressed,
          isNotNull,
        );

        final payoutFinderJan = find.ancestor(
          of: find.text('قبضت الجمعية'),
          matching: find.byType(OutlinedButton),
        );
        expect(
          tester.widget<OutlinedButton>(payoutFinderJan).onPressed,
          isNotNull,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        janContainer.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '19. AddGamaeyaScreen calculates and displays end date automatically from start date + total months',
      (tester) async {
        final item = GamaeyaItem(
          id: 1,
          name: 'جمعية النهاية',
          monthlyAmount: 1000,
          totalMonths: 10,
          payoutTurn: 5,
          startDate: DateTime.utc(2026, 3, 1),
          payoutAmount: 10000,
          paidCount: 0,
          hasReceivedPayout: false,
          createdAt: DateTime.utc(2026, 3, 1),
        );
        expect(item.endMonthYear, equals((year: 2026, month: 12)));

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );

        await tester.pumpWidget(
          _buildTestApp(container: container, child: const AddGamaeyaScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('نهاية الجمعية'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).at(2), // totalMonths field
          '6',
        );
        await tester.pumpAndSettle();

        // Calculated end date label stays rendered and updates
        expect(find.text('نهاية الجمعية'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '20. Gamaeya is in AppointmentsTab (اشتراكات | دخل متوقع | جمعيات) and removed from SettingsScreen',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await gamaeyaRepo.addGamaeya(
          name: 'جمعية المواعيد التبويب',
          monthlyAmount: 1500,
          totalMonths: 6,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 9000,
        );

        final fakeNotifications = NotificationService.test();
        final expectedRepo = ExpectedIncomeRepositoryImpl(
          db,
          notificationService: fakeNotifications,
        );
        final reminderRepo = ReminderRepositoryImpl(
          db,
          notificationService: fakeNotifications,
        );

        final container = ProviderContainer(
          overrides: [
            ...firebaseTestOverrides(db: db),
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(expenseRepo),
            expectedIncomeRepositoryProvider.overrideWithValue(expectedRepo),
            reminderRepositoryProvider.overrideWithValue(reminderRepo),
            currentMonthRemainingProvider.overrideWith(
              (ref) async => const MonthRemaining(
                yearMonth: '2026-12',
                budget: 0,
                income: 0,
                monthMoney: 0,
                expenses: 0,
                remaining: 0,
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(container: container, child: const AppointmentsTab()),
        );
        await tester.pumpAndSettle();

        expect(find.text('اشتراكات'), findsOneWidget);
        expect(find.text('دخل متوقع'), findsOneWidget);
        expect(find.text('الجمعيات'), findsOneWidget);

        await tester.tap(find.text('الجمعيات'));
        await tester.pumpAndSettle();

        expect(find.byType(GamaeyaView), findsOneWidget);
        expect(find.text('جمعية المواعيد التبويب'), findsOneWidget);

        // Verify SettingsScreen no longer has the الجمعيات entry row
        await tester.pumpWidget(
          _buildTestApp(container: container, child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('الجمعيات'), findsNothing);
        expect(find.text('تنظيم جمعياتك وأقساطها الشهرية'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '21. ThousandsSeparatorInputFormatter formats 10000 -> 10,000, 500000000 -> 500,000,000, and decimals without comma glitches',
      () {
        final intFormatter = ThousandsSeparatorInputFormatter();
        final decimalFormatter = ThousandsSeparatorInputFormatter(
          allowDecimal: true,
        );

        const empty = TextEditingValue.empty;

        expect(
          intFormatter
              .formatEditUpdate(empty, const TextEditingValue(text: '10000'))
              .text,
          equals('10,000'),
        );
        expect(
          intFormatter
              .formatEditUpdate(
                empty,
                const TextEditingValue(text: '5,00000000'),
              )
              .text,
          equals('500,000,000'),
        );
        expect(
          decimalFormatter
              .formatEditUpdate(empty, const TextEditingValue(text: '10000'))
              .text,
          equals('10,000'),
        );
        expect(
          decimalFormatter
              .formatEditUpdate(empty, const TextEditingValue(text: '10000.5'))
              .text,
          equals('10,000.5'),
        );
        expect(
          decimalFormatter
              .formatEditUpdate(
                empty,
                const TextEditingValue(text: '5,00000000'),
              )
              .text,
          equals('500,000,000'),
        );
      },
    );

    test(
      '22. Gamaeya icons use groups icon across CategoryIconHelper, seeded category, and ReminderIconHelper',
      () async {
        expect(
          CategoryIconHelper.getIcon('gamaeya'),
          equals(Icons.groups_rounded),
        );
        expect(
          ReminderIconHelper.resolveIcon('جمعية'),
          equals(Icons.groups_rounded),
        );

        final cats = await (db.select(
          db.categories,
        )..where((c) => c.name.equals('جمعيات'))).get();
        expect(cats.length, equals(1));
        expect(cats.first.icon, equals('gamaeya'));
      },
    );

    test(
      '23. Gamaeya payout notification schedule calculates due date minus offsetDays and reschedules/cancels cleanly',
      () async {
        SharedPreferences.setMockInitialValues({});
        final fakeNotif = _FakeGamaeyaNotificationService();
        final repo = GamaeyaRepositoryImpl(db, notificationService: fakeNotif);

        final id = await repo.addGamaeya(
          name: 'جمعية العربيه',
          monthlyAmount: 2000,
          totalMonths: 5,
          payoutTurn: 3, // Dec 10 + 2 months => Feb 10 2027
          startDate: DateTime.utc(2026, 12, 10),
          payoutAmount: 10000,
          reminderEnabled: true,
          reminderOffsetDays: 3,
        );

        expect(fakeNotif.rescheduleCalls, equals(1));
        expect(fakeNotif.lastGamaeyas.length, equals(1));
        final saved = fakeNotif.lastGamaeyas.first;
        expect(saved.id, equals(id));
        expect(saved.reminderEnabled, isTrue);
        expect(saved.reminderOffsetDays, equals(3));
        expect(saved.payoutDueDate, equals(DateTime.utc(2027, 2, 10)));

        final moment =
            GamaeyaNotificationCalculator.calculatePayoutNotificationMoment(
              gamaeya: saved,
              now: DateTime(2026, 12, 15, 10, 0),
            );
        expect(moment, equals(DateTime(2027, 2, 7, 9, 0)));

        final disabledMoment =
            GamaeyaNotificationCalculator.calculatePayoutNotificationMoment(
              gamaeya: saved.copyWith(reminderEnabled: false),
              now: DateTime(2026, 12, 15, 10, 0),
            );
        expect(disabledMoment, isNull);

        await repo.deleteGamaeya(id);
        expect(fakeNotif.cancelledIds, contains(id));
      },
    );

    testWidgets(
      '24. AddGamaeyaScreen formats 10000 -> 10,000 while typing and renders reminder toggle & offsets matching Expected Income',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_prompted_first_reminder_permission': true,
        });
        final fakeNotif = _FakeGamaeyaNotificationService();
        final repo = GamaeyaRepositoryImpl(db, notificationService: fakeNotif);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaRepositoryProvider.overrideWithValue(repo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(container: container, child: const AddGamaeyaScreen()),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'جمعية التذكير');
        await tester.enterText(fields.at(1), '10000');
        await tester.enterText(fields.at(2), '5');
        await tester.enterText(fields.at(3), '3');
        await tester.pump();

        expect(
          tester.widget<TextField>(fields.at(1)).controller?.text,
          equals('10,000'),
        );
        expect(
          tester.widget<TextField>(fields.at(4)).controller?.text,
          equals('50,000'),
        );

        expect(find.text('ذكّرني قبل القبض'), findsOneWidget);
        expect(find.text('يوم الميعاد'), findsOneWidget);
        expect(find.text('قبلها بيوم'), findsOneWidget);
        expect(find.text('قبلها بـ ٣ أيام'), findsOneWidget);

        final threeDaysPill = find.text('قبلها بـ ٣ أيام');
        await tester.ensureVisible(threeDaysPill);
        await tester.tap(threeDaysPill);
        await tester.pumpAndSettle();

        final saveButton = find.text('حفظ');
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        final saved = await repo.getGamaeyas();
        expect(saved.length, equals(1));
        expect(saved.first.monthlyAmount, equals(10000.0));
        expect(saved.first.reminderEnabled, isTrue);
        expect(saved.first.reminderOffsetDays, equals(3));

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '25. GamaeyaView empty state shows welcome card without redundant "إضافة جمعية" button',
      (tester) async {
        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: const Scaffold(body: GamaeyaView()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('لسه مفيش جمعيات'), findsOneWidget);
        expect(find.text('إضافة جمعية'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '26. GamaeyaDetailsScreen & AddExpenseScreen block installment when remaining < installment amount',
      (tester) async {
        final now = DateTime.now();
        final ym = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await expenseRepo.setMonthBudget(
          yearMonth: ym,
          amount: 200000, // 2,000 EGP available
        );
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية أكبر من المتاح',
          monthlyAmount: 5000, // 5,000 EGP monthly > 2,000 available
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 20000,
        );

        final container = ProviderContainer(
          overrides: [
            ...firebaseTestOverrides(db: db),
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(expenseRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('دفعت القسط'));
        await tester.pumpAndSettle();

        expect(find.text('المبلغ أكبر من الإجمالي المتوفر'), findsOneWidget);
        expect(find.textContaining('5,000'), findsOneWidget);
        expect(
          (await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId)).length,
          equals(0),
        );

        await tester.tap(find.text('تمام، فهمت'));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _buildTestApp(container: container, child: const AddExpenseScreen()),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('جمعيات'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('جمعيات'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).at(1), '5000');
        await tester.tap(find.text('حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('المبلغ أكبر من الإجمالي المتوفر'), findsOneWidget);
        expect(
          (await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId)).length,
          equals(0),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '27. Unified icons match across Expected Income, Gamaeya, Subscriptions, and RecentTransactionsSection',
      (tester) async {
        final now = DateTime.now();
        final ym = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await expenseRepo.setMonthBudget(yearMonth: ym, amount: 100000);

        final expectedRepo = ExpectedIncomeRepositoryImpl(
          db,
          notificationService: NotificationService.test(),
        );
        final farmPlanId = await expectedRepo.addPlan(
          name: 'ايجار المزرعة',
          amount: 3000000,
          frequency: ExpectedIncomeFrequency.monthly,
          firstDueDate: DateTime.utc(now.year, now.month, 1),
          reminderEnabled: false,
          reminderOffsetDays: 0,
        );
        await expectedRepo.confirmReceipt(
          planId: farmPlanId,
          dueDate: DateTime.utc(now.year, now.month, 1),
          amount: 3000000,
          receivedAt: DateTime.utc(now.year, now.month, 2, 10),
        );

        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'البيت',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 3000,
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(now.year, now.month, 2, 10),
        );
        await gamaeyaRepo.receivePayout(
          gamaeyaId: gamaeyaId,
          receivedAt: DateTime.utc(now.year, now.month, 3, 10),
        );

        final recent = await expenseRepo.getLastTransactionsForMonth(ym);
        final farmTx = recent.firstWhere(
          (t) => t.description == 'ايجار المزرعة',
        );
        final payoutTx = recent.firstWhere((t) => t.isGamaeyaPayout);

        expect(
          TransactionIconHelper.resolveTransactionVisual(farmTx).icon,
          equals(Icons.eco_outlined),
        );
        expect(
          TransactionIconHelper.resolveTransactionVisual(farmTx).color,
          equals(AppColors.mainGreen),
        );
        expect(
          TransactionIconHelper.resolveTransactionVisual(payoutTx).icon,
          equals(Icons.groups_rounded),
        );
        expect(
          ReminderIconHelper.resolveIcon('اشتراك البرنامج'),
          equals(Icons.subscriptions_outlined),
        );

        final container = ProviderContainer(
          overrides: [
            ...firebaseTestOverrides(db: db),
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(expenseRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: Scaffold(
              body: SingleChildScrollView(
                child: RecentTransactionsSection(transactions: recent),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.eco_outlined), findsOneWidget);
        expect(find.byIcon(Icons.groups_rounded), findsNWidgets(2));
        expect(find.byIcon(Icons.restaurant_rounded), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  });

  group('Gamaeya Audit Security & Money-Safety Fixes', () {
    late AppDatabase db;
    late GamaeyaRepositoryImpl gamaeyaRepo;
    late ExpenseRepositoryImpl expenseRepo;
    late _FakeGamaeyaNotificationService fakeNotif;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      setUpFirebaseTestEnvironment();
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeGamaeyaNotificationService();
      gamaeyaRepo = GamaeyaRepositoryImpl(db, notificationService: fakeNotif);
      expenseRepo = ExpenseRepositoryImpl(db);
    });

    tearDown(() async {
      tearDownFirebaseTestEnvironment();
      await db.close();
    });

    testWidgets(
      '28. Payout row is locked in UI helper and update/delete are rejected in ExpenseRepository, while counting in remaining',
      (tester) async {
        final now = DateTime.now();
        final ym = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await expenseRepo.setMonthBudget(yearMonth: ym, amount: 100000);

        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية مقبوضة',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 3000,
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: now,
        );
        final payoutTxId = await gamaeyaRepo.receivePayout(
          gamaeyaId: gamaeyaId,
          receivedAt: now,
        );

        // Payout counts as normal income in remaining (3000 - 1000 installment + 1000 budget)
        final remaining = await expenseRepo.getRemainingOfMonth(ym);
        expect(remaining.income, equals(300000));
        expect(remaining.remaining, equals(300000));

        // Repository rejects update & delete
        final foodCat = await expenseRepo.getCategoryByName('أكل');
        await expectLater(
          () => expenseRepo.updateTransaction(
            id: payoutTxId,
            amount: 50000,
            description: 'تعديل القبض',
            categoryId: foodCat!.id,
          ),
          throwsUnsupportedError,
        );
        await expectLater(
          () => expenseRepo.deleteTransaction(payoutTxId),
          throwsUnsupportedError,
        );

        // TransactionItem from repository is locked
        final recent = await expenseRepo.getLastTransactionsForMonth(ym);
        final payoutItem = recent.firstWhere((t) => t.id == payoutTxId);
        expect(payoutItem.isGamaeyaPayout, isTrue);
        expect(payoutItem.isGamaeyaPayoutLinked, isTrue);
        expect(payoutItem.isLockedFromExpenses, isTrue);

        // Legacy unlinked payout description is also locked
        final legacyTxId = await db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                amount: 200000,
                description: 'قبض جمعية قديمة',
                categoryId: foodCat!.id,
                kind: 'income',
                source: 'text',
                createdAt: now.toUtc(),
              ),
            );
        await expectLater(
          () => expenseRepo.updateTransaction(
            id: legacyTxId,
            amount: 10000,
            description: 'تغيير',
            categoryId: foodCat.id,
          ),
          throwsUnsupportedError,
        );
        await expectLater(
          () => expenseRepo.deleteTransaction(legacyTxId),
          throwsUnsupportedError,
        );

        // UI helper shows locked card pointing to الجمعيات tab without edit/delete
        final container = ProviderContainer(
          overrides: [
            ...firebaseTestOverrides(db: db),
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(expenseRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => TransactionActionsHelper.showEditSheet(
                    context: context,
                    ref: ref,
                    transaction: payoutItem,
                  ),
                  child: const Text('فتح القبض'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('فتح القبض'));
        await tester.pumpAndSettle();

        expect(
          find.text('قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح'),
          findsOneWidget,
        );
        expect(find.text('الذهاب إلى صفحة الجمعيات'), findsOneWidget);
        expect(find.text('تعديل العملية'), findsNothing);
        expect(find.text('حذف العملية'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '29. Two groups with the same name: receiving one does not mark the other',
      () async {
        final now = DateTime.utc(2026, 12, 10);
        final repo = GamaeyaRepositoryImpl(db, clock: () => now);

        final g1 = await repo.addGamaeya(
          name: 'جمعية الشغل',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );
        final g2 = await repo.addGamaeya(
          name: 'جمعية الشغل',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );

        await repo.payInstallment(gamaeyaId: g1, monthNumber: 1, paidAt: now);
        final txId1 = await repo.receivePayout(gamaeyaId: g1, receivedAt: now);

        final item1 = await repo.getGamaeyaById(g1);
        final item2 = await repo.getGamaeyaById(g2);

        expect(item1!.hasReceivedPayout, isTrue);
        expect(item1.payoutTransactionId, equals(txId1));

        expect(item2!.hasReceivedPayout, isFalse);
        expect(item2.payoutTransactionId, isNull);

        // g2 can receive its own payout independently
        await repo.payInstallment(gamaeyaId: g2, monthNumber: 1, paidAt: now);
        final txId2 = await repo.receivePayout(gamaeyaId: g2, receivedAt: now);
        expect(txId2, isNot(equals(txId1)));
        expect((await repo.getGamaeyaById(g2))!.hasReceivedPayout, isTrue);
      },
    );

    testWidgets(
      '30. Payout confirmation dialog is required ("تأكيد القبض" / "لسه") and double tap creates only one income',
      (tester) async {
        final clockNow = DateTime.utc(2026, 12, 10);
        final completer = Completer<int>();
        final innerRepo = GamaeyaRepositoryImpl(db, clock: () => clockNow);
        final gamaeyaId = await innerRepo.addGamaeya(
          name: 'جمعية القبض المؤكد',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 3000,
        );
        await innerRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);

        final delayedRepo = _DelayedPayoutGamaeyaRepository(
          db,
          innerRepo,
          onReceivePayout: (id) async {
            await completer.future;
            return innerRepo.receivePayout(gamaeyaId: id);
          },
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => clockNow),
            gamaeyaRepositoryProvider.overrideWithValue(delayedRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        // Tap "قبضت الجمعية" -> dialog opens with amount & month
        await tester.tap(find.text('قبضت الجمعية'));
        await tester.pumpAndSettle();

        expect(find.text('تأكيد قبض الجمعية'), findsOneWidget);
        expect(find.textContaining('٣,٠٠٠'), findsWidgets);
        expect(find.textContaining('ديسمبر ٢٠٢٦'), findsWidgets);
        expect(find.text('تأكيد القبض'), findsOneWidget);
        expect(find.text('لسه'), findsOneWidget);

        // Cancel with "لسه" -> no income recorded
        await tester.tap(find.text('لسه'));
        await tester.pumpAndSettle();
        expect(
          (await (db.select(
            db.transactions,
          )..where((t) => t.kind.equals('income'))).get()).length,
          equals(0),
        );

        // Tap again and confirm -> button disabled while in flight, only 1 call
        await tester.tap(find.text('قبضت الجمعية'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تأكيد القبض'));
        await tester.pump();

        // While request is running, payout button is disabled
        final payoutBtnFinder = find.ancestor(
          of: find.text('قبضت الجمعية'),
          matching: find.byType(OutlinedButton),
        );
        expect(
          tester.widget<OutlinedButton>(payoutBtnFinder).onPressed,
          isNull,
        );

        // Tapping again while disabled does nothing
        await tester.tap(find.text('قبضت الجمعية'), warnIfMissed: false);
        await tester.pump();
        expect(delayedRepo.receivePayoutCalls, equals(1));

        completer.complete(1);
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        expect(delayedRepo.receivePayoutCalls, equals(1));
        final incomes = await (db.select(
          db.transactions,
        )..where((t) => t.kind.equals('income'))).get();
        expect(incomes.length, equals(1));

        // Repository idempotency: second call throws GamaeyaPayoutAlreadyReceivedException
        await expectLater(
          () => innerRepo.receivePayout(gamaeyaId: gamaeyaId),
          throwsA(isA<GamaeyaPayoutAlreadyReceivedException>()),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '31. Cancel with payments keeps transactions, cancels reminders, shows "ملغية" in list, hides buttons, and is final',
      (tester) async {
        final now = DateTime.now();
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية ملغاة',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 4000,
          reminderEnabled: true,
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: now,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaRepositoryProvider.overrideWithValue(gamaeyaRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
        final cancelBtn = find.text('إلغاء الجمعية');
        await tester.ensureVisible(cancelBtn);
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        // Confirmation dialog explains future installments stop & existing stay
        expect(find.textContaining('الأقساط الجاية هتتوقف'), findsOneWidget);
        expect(find.textContaining('هيفضل زي ما هو'), findsOneWidget);

        await tester.tap(find.text('تأكيد الإلغاء'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('لسه ما رجّعش'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Group marked cancelled, transactions kept, notification cancelled
        final cancelledItem = await gamaeyaRepo.getGamaeyaById(gamaeyaId);
        expect(cancelledItem, isNotNull);
        expect(cancelledItem!.isCancelled, isTrue);
        expect((await db.select(db.transactions).get()).length, equals(1));
        expect(fakeNotif.cancelledIds, contains(gamaeyaId));

        // Details screen has no payment, payout, or cancel buttons
        expect(find.text('دفعت القسط'), findsNothing);
        expect(find.text('قبضت الجمعية'), findsNothing);
        expect(find.text('إلغاء الجمعية'), findsNothing);
        expect(find.text('ملغية'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsNothing);

        // List screen shows "ملغية"
        await tester.pumpWidget(
          _buildTestApp(container: container, child: const GamaeyaListScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.text('جمعية ملغاة'), findsOneWidget);
        expect(find.text('ملغية'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsNothing);

        // Repository blocks future payments and payout on cancelled group
        await expectLater(
          () =>
              gamaeyaRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2),
          throwsA(isA<GamaeyaCancelledException>()),
        );
        await expectLater(
          () => gamaeyaRepo.receivePayout(gamaeyaId: gamaeyaId),
          throwsA(isA<GamaeyaCancelledException>()),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '32. Cancel with nothing paid and nothing received deletes the group completely',
      (tester) async {
        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية لم تبدأ',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 2000,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaRepositoryProvider.overrideWithValue(gamaeyaRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final cancelBtn = find.text('إلغاء الجمعية');
        await tester.ensureVisible(cancelBtn);
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('تأكيد الإلغاء'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        expect(await gamaeyaRepo.getGamaeyaById(gamaeyaId), isNull);
        expect(fakeNotif.cancelledIds, contains(gamaeyaId));

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '33. Overdue installments are paid in order (earliest unpaid first) and several can be paid in the same calendar month',
      () async {
        // Current Cairo time: Dec 15, 2026. Gamaeya started Oct 1, 2026 (months 1=Oct, 2=Nov, 3=Dec, 4=Jan 2027)
        final decClock = DateTime.utc(2026, 12, 15, 10, 0);
        final clockedRepo = GamaeyaRepositoryImpl(db, clock: () => decClock);
        final clockedAddExpense = AddExpenseUseCase(expenseRepo, clockedRepo);
        final gamaeyaCat = await expenseRepo.getCategoryByName('جمعيات');

        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية متأخرة',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 4,
          startDate: DateTime.utc(2026, 10, 1),
          payoutAmount: 4000,
        );

        // Skipping month 1 to pay month 2 directly is rejected
        await expectLater(
          () =>
              clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2),
          throwsArgumentError,
        );

        // Pay overdue month 1, overdue month 2, and current month 3 all in Dec 2026
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await clockedAddExpense(
          amountInPiastres: 100000,
          description: 'جمعيات',
          categoryId: gamaeyaCat!.id,
          createdAt: decClock,
        );
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 3);

        final payments = await clockedRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.map((p) => p.monthNumber).toList(), equals([1, 2, 3]));

        // Future month 4 (Jan 2027) cannot be paid in Dec 2026
        await expectLater(
          () =>
              clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 4),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );
      },
    );

    testWidgets(
      '34. Pay button is disabled while request runs so confirmation dialog cannot open twice',
      (tester) async {
        final now = DateTime.now();
        final ym = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await expenseRepo.setMonthBudget(yearMonth: ym, amount: 1000000);

        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية دبل تاب',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 3000,
        );

        final remainingCompleter = Completer<MonthRemaining>();
        final slowRemainingUseCase = _CompleterGetMonthRemainingUseCase(
          expenseRepo,
          () => remainingCompleter.future,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            getMonthRemainingUseCaseProvider.overrideWithValue(
              slowRemainingUseCase,
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final payBtnFinder = find.ancestor(
          of: find.text('دفعت القسط'),
          matching: find.byType(ElevatedButton),
        );

        // First tap starts async pre-check -> button immediately disabled
        await tester.tap(find.text('دفعت القسط'));
        await tester.pump();

        expect(tester.widget<ElevatedButton>(payBtnFinder).onPressed, isNull);
        expect(slowRemainingUseCase.calls, equals(1));

        // Second tap while disabled does nothing
        await tester.tap(find.text('دفعت القسط'), warnIfMissed: false);
        await tester.pump();
        expect(slowRemainingUseCase.calls, equals(1));

        // Complete the async check -> confirmation dialog opens once
        remainingCompleter.complete(
          MonthRemaining(
            yearMonth: ym,
            budget: 1000000,
            income: 0,
            monthMoney: 1000000,
            expenses: 0,
            remaining: 1000000,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('تأكيد دفع القسط'), findsOneWidget);
        await tester.tap(find.text('تأكيد'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        final payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.length, equals(1));

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '35. Default categories (including "جمعيات") cannot be archived or deleted in ExpenseRepositoryImpl',
      () async {
        final gamaeyaCat = await expenseRepo.getCategoryByName('جمعيات');
        final foodCat = await expenseRepo.getCategoryByName('أكل');
        expect(gamaeyaCat, isNotNull);
        expect(gamaeyaCat!.isDefault, isTrue);
        expect(foodCat, isNotNull);
        expect(foodCat!.isDefault, isTrue);

        await expectLater(
          () => expenseRepo.archiveCategory(gamaeyaCat.id),
          throwsStateError,
        );
        await expectLater(
          () => expenseRepo.deleteCategory(gamaeyaCat.id),
          throwsStateError,
        );
        await expectLater(
          () => expenseRepo.archiveCategory(foodCat.id),
          throwsStateError,
        );
        await expectLater(
          () => expenseRepo.deleteCategory(foodCat.id),
          throwsStateError,
        );

        final reloadedGamaeya = await expenseRepo.getCategoryById(
          gamaeyaCat.id,
        );
        expect(reloadedGamaeya, isNotNull);
        expect(reloadedGamaeya!.isArchived, isFalse);

        // Custom category can still be archived and deleted
        final customId = await expenseRepo.addCategory(
          name: 'تصنيف مخصص',
          icon: 'other',
          color: '#4E8B7A',
          isDefault: false,
        );
        await expenseRepo.archiveCategory(customId);
        expect(
          (await expenseRepo.getCategoryById(customId))!.isArchived,
          isTrue,
        );
        expect(await expenseRepo.deleteCategory(customId), isTrue);
        expect(await expenseRepo.getCategoryById(customId), isNull);
      },
    );
  });

  group('Gamaeya Extended Coverage Tests', () {
    late AppDatabase db;
    late GamaeyaRepositoryImpl gamaeyaRepo;
    late ExpenseRepositoryImpl expenseRepo;
    late _FakeGamaeyaNotificationService fakeNotif;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      setUpFirebaseTestEnvironment();
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeGamaeyaNotificationService();
      NotificationService.testInstance = fakeNotif;
      gamaeyaRepo = GamaeyaRepositoryImpl(db, notificationService: fakeNotif);
      expenseRepo = ExpenseRepositoryImpl(db);
    });

    tearDown(() async {
      tearDownFirebaseTestEnvironment();
      await db.close();
    });

    test(
      '36. Export data shows installment under "جمعيات" and payout as "دخل" (PDF data and Excel data)',
      () async {
        const ym = '2026-12';
        await expenseRepo.setMonthBudget(yearMonth: ym, amount: 1000000);

        final gamaeyaId = await gamaeyaRepo.addGamaeya(
          name: 'جمعية التصدير',
          monthlyAmount: 1500,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4500,
        );

        await gamaeyaRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5, 10, 0),
        );
        await gamaeyaRepo.receivePayout(
          gamaeyaId: gamaeyaId,
          receivedAt: DateTime.utc(2026, 12, 15, 14, 0),
        );

        final builder = BuildMonthExportDataUseCase(expenseRepo);
        final exportData = await builder(
          yearMonth: ym,
          formatDayName: (_) => 'السبت',
          formatTime: (_) => '10:00',
          typeExpenseLabel: 'مصروف',
          typeIncomeLabel: 'دخل',
          typeSavingLabel: 'تحويش',
          monthTitle: 'ديسمبر 2026',
          categoryIncomeLabel: 'دخل',
        );

        expect(exportData, isNotNull);
        expect(
          exportData!.categories.any(
            (c) => c.name == 'جمعيات' && c.totalAmount == 150000,
          ),
          isTrue,
        );

        final installmentRow = exportData.transactions.firstWhere(
          (t) => t.kind == 'expense',
        );
        expect(installmentRow.categoryName, equals('جمعيات'));
        expect(installmentRow.typeText, equals('مصروف'));
        expect(installmentRow.amount, equals(150000));

        final payoutRow = exportData.transactions.firstWhere(
          (t) => t.kind == 'income',
        );
        expect(payoutRow.categoryName, equals('دخل'));
        expect(payoutRow.typeText, equals('دخل'));
        expect(payoutRow.amount, equals(450000));

        // Verify Excel bytes decode with installment under "جمعيات" and payout as "دخل"
        final labels = {
          'appTitle': 'باقي',
          'appName': 'باقي',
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
          'exportTypeExpense': 'مصروف',
          'exportTypeIncome': 'دخل',
          'exportTypeSaving': 'تحويش',
          'exportPageOf': 'صفحة {current} من {total}',
        };
        final xlsxBytes = ExcelExportService.generate(
          data: exportData,
          labels: labels,
        );
        final decoded = Excel.decodeBytes(xlsxBytes);
        final opsSheet = decoded['العمليات'];
        final cellTexts = opsSheet.rows
            .expand((r) => r)
            .map((c) => c?.value?.toString() ?? '')
            .toList();
        expect(cellTexts, contains('جمعيات'));
        expect(cellTexts, contains('دخل'));

        // Verify PDF generation succeeds cleanly with the export data
        final regularFont = File(
          'assets/fonts/Cairo-Regular.ttf',
        ).readAsBytesSync();
        final boldFont = File('assets/fonts/Cairo-Bold.ttf').readAsBytesSync();
        final pdfBytes = await PdfExportService.generate(
          data: exportData,
          fontRegularBytes: regularFont,
          fontBoldBytes: boldFont,
          labels: labels,
          isArabic: true,
        );
        expect(pdfBytes.length, greaterThan(100));
        expect(String.fromCharCodes(pdfBytes.take(4)), equals('%PDF'));
      },
    );

    test(
      '37. Budget warnings trigger at 80% and 100% with a gamaeya installment included in spent amount',
      () async {
        final now = DateTime.now();
        final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        await expenseRepo.setMonthBudget(
          yearMonth: ym,
          amount: 1000000, // 10,000 EGP
        );
        final foodCat = await expenseRepo.getCategoryByName('أكل');

        // 6,000 EGP regular expense
        await expenseRepo.addTransaction(
          amount: 600000,
          description: 'مقاضي',
          categoryId: foodCat!.id,
          kind: 'expense',
          source: 'text',
          createdAt: now.toUtc(),
        );

        // + 2,000 EGP gamaeya installment -> 8,000 EGP = 80%
        final g1 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية ٨٠٪',
          monthlyAmount: 2000,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 6000,
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: g1,
          monthNumber: 1,
          paidAt: now.toUtc(),
        );

        final rem80 = await expenseRepo.getRemainingOfMonth(ym);
        expect(rem80.expenses, equals(800000));
        await BudgetMonitorController.evaluateAndNotify(
          totalBudget: rem80.budget / 100.0,
          spentAmount: rem80.expenses / 100.0,
          currentMonthKey: ym,
        );
        expect(fakeNotif.budgetWarningCount, equals(1));
        expect(fakeNotif.lastWarningRemaining, equals(2000.0));

        // + another 2,000 EGP gamaeya installment -> 10,000 EGP = 100%
        final g2 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية ١٠٠٪',
          monthlyAmount: 2000,
          totalMonths: 3,
          payoutTurn: 3,
          startDate: DateTime.utc(now.year, now.month, 1),
          payoutAmount: 6000,
        );
        await gamaeyaRepo.payInstallment(
          gamaeyaId: g2,
          monthNumber: 1,
          paidAt: now.toUtc(),
        );

        final rem100 = await expenseRepo.getRemainingOfMonth(ym);
        expect(rem100.expenses, equals(1000000));
        await BudgetMonitorController.evaluateAndNotify(
          totalBudget: rem100.budget / 100.0,
          spentAmount: rem100.expenses / 100.0,
          currentMonthKey: ym,
        );
        expect(fakeNotif.budgetWarningCount, equals(2));
        expect(fakeNotif.lastWarningRemaining, equals(0.0));
      },
    );

    test(
      '38. One-month group handles installment and payout in the same month',
      () async {
        final decClock = DateTime.utc(2026, 12, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 500000);

        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية شهر واحد',
          monthlyAmount: 2000,
          totalMonths: 1,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 2000,
        );

        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        final payoutTxId = await clockedRepo.receivePayout(
          gamaeyaId: gamaeyaId,
        );

        final item = await clockedRepo.getGamaeyaById(gamaeyaId);
        expect(item, isNotNull);
        expect(item!.isCompleted, isTrue);
        expect(item.hasReceivedPayout, isTrue);
        expect(item.payoutTransactionId, equals(payoutTxId));
        expect(item.remainingMonths, equals(0));
        expect(item.endMonthYear, equals((year: 2026, month: 12)));
        expect(item.payoutMonthYear, equals((year: 2026, month: 12)));

        final rem = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(rem.expenses, equals(200000));
        expect(rem.income, equals(200000));
        expect(rem.remaining, equals(500000));
      },
    );

    test(
      '39. Month boundaries across Cairo DST change months (April->May and October->November)',
      () async {
        // Gamaeya starts April 2026 (month 1 = Apr, 2 = May, ..., 7 = Oct, 8 = Nov)
        final setupRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 4, 15, 10, 0),
          notificationService: fakeNotif,
        );
        final gamaeyaId = await setupRepo.addGamaeya(
          name: 'جمعية التوقيت الصيفي',
          monthlyAmount: 1000,
          totalMonths: 8,
          payoutTurn: 7,
          startDate: DateTime.utc(2026, 4, 1),
          payoutAmount: 8000,
        );

        // Pay month 1 in April
        await setupRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);

        // April 30 20:59Z = April 30 22:59 Cairo (UTC+2 -> UTC+3 started Apr 24, so wait: Apr 30 is UTC+3!
        // Apr 30 20:59Z = Apr 30 23:59 Cairo (still April!), Apr 30 21:00Z = May 1 00:00 Cairo (May!).)
        final aprLastMinuteRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 4, 30, 20, 59),
          notificationService: fakeNotif,
        );
        await expectLater(
          () => aprLastMinuteRepo.payInstallment(
            gamaeyaId: gamaeyaId,
            monthNumber: 2,
          ),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );

        // 1 minute later: 2026-04-30 21:00Z == 2026-05-01 00:00 Cairo -> Month 2 IS due and counts in 2026-05!
        final mayStartRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 4, 30, 21, 0),
          notificationService: fakeNotif,
        );
        await mayStartRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2);
        expect(
          (await expenseRepo.getRemainingOfMonth('2026-04')).expenses,
          equals(100000),
        );
        expect(
          (await expenseRepo.getRemainingOfMonth('2026-05')).expenses,
          equals(100000),
        );

        // DST ends Oct 29, 2026 (back to UTC+2):
        // 2026-10-31 21:30Z == 2026-10-31 23:30 Cairo (still October 2026!)
        final octEndRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 10, 31, 21, 30),
          notificationService: fakeNotif,
        );
        for (int m = 3; m <= 7; m++) {
          await octEndRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: m);
        }
        // Month 8 (Nov) is NOT due at Oct 31 23:30 Cairo
        await expectLater(
          () => octEndRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 8),
          throwsA(isA<GamaeyaInstallmentNotDueYetException>()),
        );
        expect(
          (await expenseRepo.getRemainingOfMonth('2026-10')).expenses,
          equals(500000), // months 3..7
        );

        // 2026-10-31 22:00Z == 2026-11-01 00:00 Cairo -> Month 8 IS due and counts in 2026-11!
        final novStartRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 10, 31, 22, 0),
          notificationService: fakeNotif,
        );
        await novStartRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 8);
        expect(
          (await expenseRepo.getRemainingOfMonth('2026-11')).expenses,
          equals(100000),
        );
      },
    );

    testWidgets(
      '40. AddGamaeyaScreen renders in dark mode and RTL on narrow viewport without overflow',
      (tester) async {
        final prevIsDark = AppColors.isDark;
        AppColors.isDark = true;
        addTearDown(() {
          AppColors.isDark = prevIsDark;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('ar'),
              theme: ThemeData.dark(),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: AddGamaeyaScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('جمعية جديدة'), findsOneWidget);
        expect(find.text('اسم الجمعية'), findsOneWidget);
        expect(find.text('ذكّرني قبل القبض'), findsOneWidget);

        // Enter values to also render calculated end date & payout date summary banner
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(1), '1000');
        await tester.enterText(fields.at(2), '5');
        await tester.enterText(fields.at(3), '3');
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '41. Payout can never be received in any month before the payout month (repository & UI)',
      (tester) async {
        final setupRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 10, 5),
          notificationService: fakeNotif,
        );
        final gamaeyaId = await setupRepo.addGamaeya(
          name: 'جمعية الدور الرابع',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 4, // Oct(1), Nov(2), Dec(3), Jan 2027(4)
          startDate: DateTime.utc(2026, 10, 1),
          payoutAmount: 5000,
        );

        // Every instant before 2027-01-01 00:00 Cairo (2026-12-31 22:00Z) must fail
        for (final earlyInstant in [
          DateTime.utc(2026, 10, 15),
          DateTime.utc(2026, 11, 20),
          DateTime.utc(2026, 12, 31, 21, 59), // 23:59 Cairo on Dec 31
        ]) {
          final earlyRepo = GamaeyaRepositoryImpl(
            db,
            clock: () => earlyInstant,
            notificationService: fakeNotif,
          );
          await expectLater(
            () => earlyRepo.receivePayout(gamaeyaId: gamaeyaId),
            throwsA(isA<GamaeyaPayoutNotDueYetException>()),
          );
        }
        expect((await db.select(db.transactions).get()), isEmpty);
        expect(
          (await setupRepo.getGamaeyaById(gamaeyaId))!.hasReceivedPayout,
          isFalse,
        );

        // UI also disables "قبضت الجمعية" before payout month
        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 31, 21, 59),
            ),
          ],
        );
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final payoutBtn = find.ancestor(
          of: find.text('قبضت الجمعية'),
          matching: find.byType(OutlinedButton),
        );
        expect(tester.widget<OutlinedButton>(payoutBtn).onPressed, isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));

        // At 2026-12-31 22:00Z == 2027-01-01 00:00 Cairo -> succeeds once due installments are paid
        final janRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => DateTime.utc(2026, 12, 31, 22, 0),
          notificationService: fakeNotif,
        );
        await janRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await janRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2);
        await janRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 3);
        await janRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 4);
        final txId = await janRepo.receivePayout(gamaeyaId: gamaeyaId);
        expect(txId, greaterThan(0));
      },
    );

    testWidgets(
      '42. Cancel after payout with unpaid installments is rejected in repo, cancel button is disabled, and "لسه عليك N قسط" + amount is shown on card and details screen',
      (tester) async {
        final decClock = DateTime.utc(2026, 12, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );

        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية بعد القبض',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );

        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await clockedRepo.receivePayout(gamaeyaId: gamaeyaId);

        // Repository refuses cancel
        await expectLater(
          () => clockedRepo.cancelGamaeya(gamaeyaId),
          throwsA(isA<GamaeyaCannotCancelAfterPayoutException>()),
        );
        final itemAfterRefusal = await clockedRepo.getGamaeyaById(gamaeyaId);
        expect(itemAfterRefusal!.isCancelled, isFalse);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => decClock),
          ],
        );

        // Details screen: cancel button disabled and notice shows "لسه عليك ٣ قسط (٣,٠٠٠ جنيه)"
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('لسه عليك ٣ قسط (٣,٠٠٠ جنيه)'), findsOneWidget);
        final cancelBtnFinder = find.ancestor(
          of: find.text('إلغاء الجمعية'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        expect(cancelBtnFinder, findsOneWidget);
        expect(
          tester.widget<ButtonStyleButton>(cancelBtnFinder).onPressed,
          isNull,
        );

        // List screen card also shows "لسه عليك ٣ قسط (٣,٠٠٠ جنيه)"
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: const GamaeyaListScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('لسه عليك ٣ قسط (٣,٠٠٠ جنيه)'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '43. Fully paid and payout received shows "اكتملت" with no cancel and no payment buttons',
      (tester) async {
        final novClock = DateTime.utc(2026, 11, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => novClock,
          notificationService: fakeNotif,
        );

        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية خلصانة',
          monthlyAmount: 1000,
          totalMonths: 2,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 10, 1),
          payoutAmount: 2000,
        );

        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2);
        await clockedRepo.receivePayout(gamaeyaId: gamaeyaId);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => novClock),
          ],
        );

        // List screen shows "اكتملت"
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: const GamaeyaListScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('اكتملت'), findsOneWidget);
        expect(find.text('مكتملة'), findsNothing);

        // Details screen shows "اكتملت" and hides cancel, payment, and payout buttons
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('اكتملت'), findsOneWidget);
        expect(find.text('إلغاء الجمعية'), findsNothing);
        expect(find.text('دفعت القسط'), findsNothing);
        expect(find.text('قبضت الجمعية'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '44. Cancelled group is still returned by list provider and collapses into "ملغية" section when list is crowded',
      (tester) async {
        final decClock = DateTime.utc(2026, 12, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );

        for (int i = 1; i <= 3; i++) {
          await clockedRepo.addGamaeya(
            name: 'جمعية نشطة $i',
            monthlyAmount: 500,
            totalMonths: 4,
            payoutTurn: 2,
            startDate: DateTime.utc(2026, 12, 1),
            payoutAmount: 2000,
          );
        }

        final cancelledId = await clockedRepo.addGamaeya(
          name: 'جمعية ملغاة مزدحمة',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 5000,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: cancelledId,
          monthNumber: 1,
        );
        await clockedRepo.cancelGamaeya(cancelledId);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => decClock),
          ],
        );

        // In UI when crowded (4 groups with active + cancelled), cancelled is in collapsed "ملغية" section at bottom
        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: const GamaeyaListScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // List provider still returns the cancelled group
        final allFromProvider =
            container.read(gamaeyasStreamProvider).value ?? [];
        expect(allFromProvider.length, equals(4));
        expect(
          allFromProvider.any((g) => g.id == cancelledId && g.isCancelled),
          isTrue,
        );

        // Available provider excludes cancelled group
        final available = container.read(availableGamaeyasProvider).value ?? [];
        expect(available.any((g) => g.id == cancelledId), isFalse);

        expect(find.text('جمعية نشطة 1'), findsOneWidget);
        expect(find.text('جمعية ملغاة مزدحمة'), findsNothing);

        // Scroll to the bottom of the list to reveal collapsed "ملغية" section
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(find.text('ملغية'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsNothing);
        expect(find.text('جمعية ملغاة مزدحمة'), findsNothing);

        // Expand collapsed "ملغية" section -> reveals cancelled card
        await tester.ensureVisible(find.text('ملغية'));
        await tester.tap(find.text('ملغية'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('جمعية ملغاة مزدحمة'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '45. Payout is rejected at repository level while any due installment is unpaid',
      () async {
        final janClock = DateTime.utc(2027, 1, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => janClock,
          notificationService: fakeNotif,
        );
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية دفع قبل القبض',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 2, // Dec 2026 (1), Jan 2027 (2)
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );

        // 2 due installments unpaid -> rejected
        await expectLater(
          () => clockedRepo.receivePayout(gamaeyaId: gamaeyaId),
          throwsA(
            isA<GamaeyaUnpaidInstallmentsBeforePayoutException>()
                .having((e) => e.unpaidCount, 'unpaidCount', 2),
          ),
        );

        // Pay month 1 -> 1 due installment still unpaid -> still rejected
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await expectLater(
          () => clockedRepo.receivePayout(gamaeyaId: gamaeyaId),
          throwsA(
            isA<GamaeyaUnpaidInstallmentsBeforePayoutException>()
                .having((e) => e.unpaidCount, 'unpaidCount', 1),
          ),
        );

        // Pay month 2 -> all due installments paid -> payout succeeds
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 2);
        final txId = await clockedRepo.receivePayout(gamaeyaId: gamaeyaId);
        expect(txId, greaterThan(0));
      },
    );

    testWidgets(
      '46. Tapping payout with 1 due unpaid installment shows dialog, pays installment, deducts balance, and requires tapping payout again',
      (tester) async {
        final decClock = DateTime.utc(2026, 12, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 500000);
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية القسط الأول',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 3000,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => decClock),
            gamaeyaRepositoryProvider.overrideWithValue(clockedRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('قبضت الجمعية'));
        await tester.pumpAndSettle();

        expect(find.text('لازم تدفع القسط الشهري الأول'), findsOneWidget);
        await tester.tap(find.text('دفعت القسط').last);
        await tester.pumpAndSettle();

        // Installment recorded and balance deducted, payout NOT auto-recorded
        final remAfterPay = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(remAfterPay.expenses, equals(100000));
        expect(remAfterPay.remaining, equals(400000));
        expect((await clockedRepo.getGamaeyaById(gamaeyaId))!.hasReceivedPayout, isFalse);

        // User taps payout again -> now confirmation opens and payout succeeds
        await tester.tap(find.text('قبضت الجمعية'));
        await tester.pumpAndSettle();
        expect(find.text('تأكيد قبض الجمعية'), findsOneWidget);
        await tester.tap(find.text('تأكيد القبض'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        expect((await clockedRepo.getGamaeyaById(gamaeyaId))!.hasReceivedPayout, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      '47. Several unpaid due installments are paid one by one through the dialog before payout',
      (tester) async {
        final janClock = DateTime.utc(2027, 1, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => janClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2027-01', amount: 500000);
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية قسطين',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => janClock),
            gamaeyaRepositoryProvider.overrideWithValue(clockedRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('قبضت الجمعية'));
        await tester.pumpAndSettle();

        expect(find.text('لسه عليك ٢ قسط، ادفعهم الأول'), findsOneWidget);
        await tester.tap(find.text('دفعت القسط').last);
        await tester.pumpAndSettle();

        // Re-checks and asks for the remaining 1 installment
        expect(find.text('لازم تدفع القسط الشهري الأول'), findsOneWidget);
        await tester.tap(find.text('دفعت القسط').last);
        await tester.pumpAndSettle();

        // Both due installments paid, payout still not auto-recorded
        final payments = await clockedRepo.getPaymentsForGamaeya(gamaeyaId);
        expect(payments.map((p) => p.monthNumber).toList(), equals([1, 2]));
        expect((await clockedRepo.getGamaeyaById(gamaeyaId))!.hasReceivedPayout, isFalse);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '48. Concurrent double calls cannot record two payouts or two installments for the same month',
      () async {
        final decClock = DateTime.utc(2026, 12, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية التزامن',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 3000,
        );

        final payResults = await Future.wait([
          clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1)
              .then<Object>((v) => v, onError: (e) => e),
          clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1)
              .then<Object>((v) => v, onError: (e) => e),
        ]);
        expect(payResults.whereType<int>().length, equals(1));
        expect(payResults.whereType<DuplicateGamaeyaPaymentException>().length, equals(1));

        final payoutResults = await Future.wait([
          clockedRepo.receivePayout(gamaeyaId: gamaeyaId)
              .then<Object>((v) => v, onError: (e) => e),
          clockedRepo.receivePayout(gamaeyaId: gamaeyaId)
              .then<Object>((v) => v, onError: (e) => e),
        ]);
        expect(payoutResults.whereType<int>().length, equals(1));
        expect(
          payoutResults.whereType<GamaeyaPayoutAlreadyReceivedException>().length,
          equals(1),
        );
      },
    );

    test(
      '49. Month details lists installment expense first then payout income with exact net',
      () async {
        final decClock = DateTime.utc(2026, 12, 10, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية الشهر',
          monthlyAmount: 1000,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 3000,
        );

        await clockedRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5, 10, 0),
        );
        await clockedRepo.receivePayout(
          gamaeyaId: gamaeyaId,
          receivedAt: DateTime.utc(2026, 12, 15, 10, 0),
        );

        final monthTxs = await expenseRepo.getAllTransactionsForMonth('2026-12');
        expect(monthTxs.length, equals(2));
        expect(monthTxs[0].kind, equals('expense'));
        expect(monthTxs[0].description, contains('قسط جمعية جمعية الشهر'));
        expect(monthTxs[0].amount, equals(100000));
        expect(monthTxs[1].kind, equals('income'));
        expect(monthTxs[1].description, equals('قبض جمعية جمعية الشهر'));
        expect(monthTxs[1].amount, equals(300000));

        final remaining = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(remaining.income, equals(300000));
        expect(remaining.expenses, equals(100000));
        expect(remaining.remaining, equals(300000)); // 1000 budget + 3000 payout - 1000 installment
      },
    );

    test(
      '50. Full refund at cancel records one income = total paid, cancels in one transaction, raises balance, and locks refund row',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 500000);
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية الاسترجاع الكامل',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 11, 1),
          payoutAmount: 4000,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 11, 5),
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 2,
          paidAt: DateTime.utc(2026, 12, 5),
        );

        final wasDeleted = await clockedRepo.cancelGamaeya(
          gamaeyaId,
          refundAmountInPiastres: 200000,
          refundedAt: DateTime.utc(2026, 12, 15),
        );
        expect(wasDeleted, isFalse);

        final item = await clockedRepo.getGamaeyaById(gamaeyaId);
        expect(item!.isCancelled, isTrue);
        expect(item.totalPaidAmount, equals(2000.0));
        expect(item.totalRefundedAmount, equals(2000.0));
        expect(item.hasRefundableRemaining, isFalse);

        // Installment expenses row stays in DB; monthly netSpent/netIncome apply Dec's 1000 installment against 2000 refund
        final remaining = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(remaining.expenses, equals(0));
        expect(remaining.income, equals(100000));
        expect(remaining.remaining, equals(600000));

        // Refund row is locked from expense edit/delete
        final monthTxs = await expenseRepo.getAllTransactionsForMonth('2026-12');
        final refundTx = monthTxs.firstWhere(
          (t) => t.description == 'استرجاع جمعية جمعية الاسترجاع الكامل',
        );
        expect(refundTx.isGamaeyaRefund, isTrue);
        expect(refundTx.isLockedFromExpenses, isTrue);
        await expectLater(
          () => expenseRepo.deleteTransaction(refundTx.id),
          throwsA(isA<GamaeyaLockedExpenseException>()),
        );
      },
    );

    testWidgets(
      '51. Partial refund at cancel then later refund of remainder updates card text and hides button when Y == X',
      (tester) async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 500000);
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية جزئي',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 11, 1),
          payoutAmount: 4000,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 11, 5),
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gamaeyaId,
          monthNumber: 2,
          paidAt: DateTime.utc(2026, 12, 5),
        );

        await clockedRepo.cancelGamaeya(
          gamaeyaId,
          refundAmountInPiastres: 50000,
          refundedAt: DateTime.utc(2026, 12, 15),
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => decClock),
            gamaeyaRepositoryProvider.overrideWithValue(clockedRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final paid2000 = GamaeyaFormatHelper.formatAmount(2000, isArabic: true);
        final refunded500 = GamaeyaFormatHelper.formatAmount(500, isArabic: true);
        expect(find.text('ملغاة · دفعت $paid2000 · رجع $refunded500'), findsOneWidget);
        expect(find.text('صاحب الجمعية رجّع فلوسي'), findsOneWidget);

        await tester.tap(find.text('صاحب الجمعية رجّع فلوسي'));
        await tester.pumpAndSettle();

        // Pre-filled with remainder 1,500 -> tap حفظ
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        expect(find.text('ملغاة · دفعت $paid2000 · رجع $paid2000'), findsOneWidget);
        expect(find.text('صاحب الجمعية رجّع فلوسي'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '52. Refund above refundable remainder is rejected and two quick saves cannot exceed it',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية حد الاسترجاع',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);
        await clockedRepo.cancelGamaeya(
          gamaeyaId,
          refundAmountInPiastres: 40000,
          refundedAt: decClock,
        );

        // Above remaining (600) -> rejected
        await expectLater(
          () => clockedRepo.recordGamaeyaRefund(
            gamaeyaId: gamaeyaId,
            amountInPiastres: 60001,
            refundedAt: decClock,
          ),
          throwsA(isA<GamaeyaRefundExceedsPaidException>()),
        );

        // Two concurrent saves of 600 -> only one succeeds
        final results = await Future.wait([
          clockedRepo
              .recordGamaeyaRefund(
                gamaeyaId: gamaeyaId,
                amountInPiastres: 60000,
                refundedAt: decClock,
              )
              .then<Object>((v) => v, onError: (e) => e),
          clockedRepo
              .recordGamaeyaRefund(
                gamaeyaId: gamaeyaId,
                amountInPiastres: 60000,
                refundedAt: decClock,
              )
              .then<Object>((v) => v, onError: (e) => e),
        ]);
        expect(results.whereType<int>().length, equals(1));
        expect(
          results.whereType<GamaeyaRefundExceedsPaidException>().length,
          equals(1),
        );
      },
    );

    testWidgets(
      '53. Dismissing cancel-refund dialog cancels nothing, and "لسه ما رجّعش" cancels with zero refund',
      (tester) async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        final gamaeyaId = await clockedRepo.addGamaeya(
          name: 'جمعية تراجع',
          monthlyAmount: 1000,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 4000,
        );
        await clockedRepo.payInstallment(gamaeyaId: gamaeyaId, monthNumber: 1);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gamaeyaClockProvider.overrideWithValue(() => decClock),
            gamaeyaRepositoryProvider.overrideWithValue(clockedRepo),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            container: container,
            child: GamaeyaDetailsScreen(gamaeyaId: gamaeyaId),
          ),
        );
        await tester.pumpAndSettle();

        final cancelBtn = find.text('إلغاء الجمعية');
        await tester.ensureVisible(cancelBtn);
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('تأكيد الإلغاء'));
        await tester.pumpAndSettle();

        expect(find.text('المنظّم رجّع فلوسك؟'), findsOneWidget);

        // Dismiss dialog by tapping barrier outside
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect((await clockedRepo.getGamaeyaById(gamaeyaId))!.isCancelled, isFalse);

        // Now cancel again and pick "لسه ما رجّعش"
        await tester.ensureVisible(find.text('إلغاء الجمعية'));
        await tester.tap(find.text('إلغاء الجمعية'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تأكيد الإلغاء'));
        await tester.pumpAndSettle();
        expect(find.text('المنظّم رجّع فلوسك؟'), findsOneWidget);
        await tester.tap(find.text('لسه ما رجّعش'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        final cancelled = await clockedRepo.getGamaeyaById(gamaeyaId);
        expect(cancelled!.isCancelled, isTrue);
        expect(cancelled.totalRefundedAmount, equals(0.0));
        expect(
          (await (db.select(db.transactions)..where((t) => t.kind.equals('income'))).get()),
          isEmpty,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    test(
      '54. Gamaeya with nothing paid still deletes on cancel, and received-with-unpaid still refuses cancel',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );

        final unpaidId = await clockedRepo.addGamaeya(
          name: 'جمعية بدون دفع',
          monthlyAmount: 500,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 1500,
        );
        final deleted = await clockedRepo.cancelGamaeya(unpaidId);
        expect(deleted, isTrue);
        expect(await clockedRepo.getGamaeyaById(unpaidId), isNull);

        final receivedId = await clockedRepo.addGamaeya(
          name: 'جمعية مقبوضة بأقساط',
          monthlyAmount: 500,
          totalMonths: 3,
          payoutTurn: 1,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 1500,
        );
        await clockedRepo.payInstallment(gamaeyaId: receivedId, monthNumber: 1);
        await clockedRepo.receivePayout(gamaeyaId: receivedId);
        await expectLater(
          () => clockedRepo.cancelGamaeya(receivedId),
          throwsA(isA<GamaeyaCannotCancelAfterPayoutException>()),
        );
      },
    );

    test(
      '55. Refund equal to installment in same month sets netSpent=0, hides "جمعيات" category, keeps income=0 and remaining unchanged',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        final gId = await clockedRepo.addGamaeya(
          name: 'جمعية التساوي',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 2000,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5),
        );
        final beforeCancel = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(beforeCancel.expenses, equals(50000));
        expect(beforeCancel.remaining, equals(50000));

        await clockedRepo.cancelGamaeya(
          gId,
          refundAmountInPiastres: 50000,
          refundedAt: DateTime.utc(2026, 12, 15),
        );

        final afterRefund = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(afterRefund.expenses, equals(0));
        expect(afterRefund.income, equals(0));
        expect(afterRefund.remaining, equals(100000)); // budget 1000 - 500 + 500 = 1000

        final cats = await expenseRepo.getTotalsPerCategoryPerMonth('2026-12');
        expect(cats.any((c) => c.category.name == 'جمعيات'), isFalse);

        // Refund row itself stays visible in day/month transactions
        final allTxs = await expenseRepo.getAllTransactionsForMonth('2026-12');
        expect(allTxs.any((t) => t.isGamaeyaRefund && t.amount == 50000), isTrue);
      },
    );

    test(
      '56. Partial refund reduces netSpent by refund, reduces "جمعيات" category, and keeps remaining unchanged',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        final gId = await clockedRepo.addGamaeya(
          name: 'جمعية جزئي نفس الشهر',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 2000,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5),
        );
        await clockedRepo.cancelGamaeya(
          gId,
          refundAmountInPiastres: 20000,
          refundedAt: DateTime.utc(2026, 12, 15),
        );

        final rem = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(rem.expenses, equals(30000));
        expect(rem.income, equals(0));
        expect(rem.remaining, equals(70000));

        final cats = await expenseRepo.getTotalsPerCategoryPerMonth('2026-12');
        final gCat = cats.firstWhere((c) => c.category.name == 'جمعيات');
        expect(gCat.totalAmount, equals(30000));
      },
    );

    test(
      '57. Refund in a later month only offsets that month\'s own installments; excess stays income; remaining unchanged in both months',
      () async {
        final janClock = DateTime.utc(2027, 1, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => janClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        await expenseRepo.setMonthBudget(yearMonth: '2027-01', amount: 100000);
        final foodCat = await expenseRepo.getCategoryByName('أكل');
        await expenseRepo.addTransaction(
          amount: 20000,
          description: 'غدا',
          categoryId: foodCat!.id,
          kind: 'expense',
          source: 'text',
          createdAt: DateTime.utc(2027, 1, 3),
        );

        final gId = await clockedRepo.addGamaeya(
          name: 'جمعية شهرين',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 3,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 2000,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5),
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gId,
          monthNumber: 2,
          paidAt: DateTime.utc(2027, 1, 5),
        );
        // Full 1000 refund arrives in Jan 2027 (which only has 500 gamaeya installment + 200 food)
        await clockedRepo.cancelGamaeya(
          gId,
          refundAmountInPiastres: 100000,
          refundedAt: DateTime.utc(2027, 1, 15),
        );

        final decRem = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(decRem.expenses, equals(50000));
        expect(decRem.income, equals(0));
        expect(decRem.remaining, equals(50000));

        final janRem = await expenseRepo.getRemainingOfMonth('2027-01');
        // Jan's 500 gamaeya installment is cancelled out, food 200 stays spent; excess 500 stays income
        expect(janRem.expenses, equals(20000));
        expect(janRem.income, equals(50000));
        expect(janRem.remaining, equals(130000)); // 1000 budget + 500 excess - 200 food = 1300

        final janCats = await expenseRepo.getTotalsPerCategoryPerMonth('2027-01');
        expect(janCats.any((c) => c.category.name == 'جمعيات'), isFalse);
        expect(janCats.firstWhere((c) => c.category.name == 'أكل').totalAmount, equals(20000));
      },
    );

    test(
      '58. Two gamaeyas with refunds in the same month aggregate cleanly',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 300000);
        final g1 = await clockedRepo.addGamaeya(
          name: 'جمعية ١',
          monthlyAmount: 500,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 1500,
        );
        final g2 = await clockedRepo.addGamaeya(
          name: 'جمعية ٢',
          monthlyAmount: 400,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 1200,
        );
        await clockedRepo.payInstallment(gamaeyaId: g1, monthNumber: 1);
        await clockedRepo.payInstallment(gamaeyaId: g2, monthNumber: 1);
        await clockedRepo.cancelGamaeya(g1, refundAmountInPiastres: 50000, refundedAt: decClock);
        await clockedRepo.cancelGamaeya(g2, refundAmountInPiastres: 20000, refundedAt: decClock);

        final rem = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(rem.expenses, equals(20000)); // 900 - 700 = 200
        expect(rem.income, equals(0));
        expect(rem.remaining, equals(280000));

        final cats = await expenseRepo.getTotalsPerCategoryPerMonth('2026-12');
        expect(cats.firstWhere((c) => c.category.name == 'جمعيات').totalAmount, equals(20000));
      },
    );

    test(
      '59. Budget warning and insights percentage use netSpent, and month with no refunds is unchanged',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        final foodCat = await expenseRepo.getCategoryByName('أكل');
        await expenseRepo.addTransaction(
          amount: 40000,
          description: 'سوبر ماركت',
          categoryId: foodCat!.id,
          kind: 'expense',
          source: 'text',
          createdAt: DateTime.utc(2026, 12, 3),
        );
        final gId = await clockedRepo.addGamaeya(
          name: 'جمعية التحذير',
          monthlyAmount: 500,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 1500,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5),
        );

        // Before refund: 900 / 1000 = 90% >= 80% warning
        final before = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(before.expenses, equals(90000));
        expect(
          BudgetMonitorController.isThresholdReached(
            totalBudget: before.monthMoney / 100.0,
            spentAmount: before.expenses / 100.0,
          ),
          isTrue,
        );

        // Refund 500 -> netSpent = 400 / 1000 = 40% -> no longer >= 80%
        await clockedRepo.cancelGamaeya(
          gId,
          refundAmountInPiastres: 50000,
          refundedAt: decClock,
        );
        final after = await expenseRepo.getRemainingOfMonth('2026-12');
        expect(after.expenses, equals(40000));
        expect(
          BudgetMonitorController.isThresholdReached(
            totalBudget: after.monthMoney / 100.0,
            spentAmount: after.expenses / 100.0,
          ),
          isFalse,
        );
        final insights = MonthInsightsCalculator.calculate(
          year: 2026,
          month: 12,
          remainingPiastres: after.remaining,
          spentPiastres: after.expenses,
          monthMoneyPiastres: after.monthMoney,
          prevMonthSpentPiastres: null,
          currMonthName: 'ديسمبر',
          prevMonthName: 'نوفمبر',
          now: decClock,
        );
        expect(insights.comparisonText, contains('٤٠٪'));

        // Month with no refunds (Nov 2026) is completely unchanged
        await expenseRepo.setMonthBudget(yearMonth: '2026-11', amount: 100000);
        await expenseRepo.addTransaction(
          amount: 25000,
          description: 'أكل',
          categoryId: foodCat.id,
          kind: 'expense',
          source: 'text',
          createdAt: DateTime.utc(2026, 11, 5),
        );
        final nov = await expenseRepo.getRemainingOfMonth('2026-11');
        expect(nov.expenses, equals(25000));
        expect(nov.income, equals(0));
        expect(nov.remaining, equals(75000));
      },
    );

    test(
      '60. PDF and Excel exports match screen totals (netSpent/netIncome) and include reconciling line',
      () async {
        final decClock = DateTime.utc(2026, 12, 15, 12, 0);
        final clockedRepo = GamaeyaRepositoryImpl(
          db,
          clock: () => decClock,
          notificationService: fakeNotif,
        );
        await expenseRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        final gId = await clockedRepo.addGamaeya(
          name: 'جمعية التصدير',
          monthlyAmount: 500,
          totalMonths: 3,
          payoutTurn: 2,
          startDate: DateTime.utc(2026, 12, 1),
          payoutAmount: 1500,
        );
        await clockedRepo.payInstallment(
          gamaeyaId: gId,
          monthNumber: 1,
          paidAt: DateTime.utc(2026, 12, 5),
        );
        await clockedRepo.cancelGamaeya(
          gId,
          refundAmountInPiastres: 50000,
          refundedAt: decClock,
        );

        final buildUseCase = BuildMonthExportDataUseCase(expenseRepo);
        final exportData = await buildUseCase(
          yearMonth: '2026-12',
          formatDayName: (_) => 'السبت',
          formatTime: (_) => '12:00',
          typeExpenseLabel: 'مصروف',
          typeIncomeLabel: 'دخل',
          typeSavingLabel: 'تحويش',
          monthTitle: 'ديسمبر ٢٠٢٦',
          categoryIncomeLabel: 'دخل',
        );
        expect(exportData, isNotNull);
        expect(exportData!.expenses, equals(0));
        expect(exportData.income, equals(0));
        expect(exportData.remaining, equals(100000));
        expect(exportData.appliedGamaeyaRefund, equals(50000));
        expect(exportData.categories, isEmpty);

        final regularFont = File(
          'assets/fonts/Cairo-Regular.ttf',
        ).readAsBytesSync();
        final boldFont = File('assets/fonts/Cairo-Bold.ttf').readAsBytesSync();
        const labels = {
          'exportReportTitle': 'تقرير مصاريف الشهر',
          'exportSummaryTitle': 'الملخص',
          'exportTotalExpenses': 'إجمالي المصاريف',
          'exportRemainingAmount': 'المبلغ المتبقي',
          'exportMonthBudget': 'ميزانية الشهر',
          'exportTotalIncome': 'إجمالي الدخل',
          'exportOperationsCount': 'عدد العمليات',
          'exportDailyTitle': 'توزيع المصاريف اليومية',
          'exportCategoriesTitle': 'التصنيفات',
          'exportOperationsTitle': 'العمليات',
          'exportTypeExpense': 'مصروف',
          'exportTypeIncome': 'دخل',
          'exportTypeSaving': 'تحويش',
          'exportTotalLabel': 'الإجمالي العام',
          'exportPageOf': 'صفحة {current} من {total}',
          'currencyEgp': 'جنيه',
        };
        final pdfBytes = await PdfExportService.generate(
          data: exportData,
          fontRegularBytes: regularFont,
          fontBoldBytes: boldFont,
          labels: labels,
          isArabic: true,
        );
        expect(pdfBytes.length, greaterThan(100));

        final excelBytes = ExcelExportService.generate(
          data: exportData,
          labels: labels,
        );
        final excel = Excel.decodeBytes(excelBytes);
        final opsSheet = excel['العمليات'];
        final allCellTexts = opsSheet.rows
            .expand((r) => r)
            .map((c) => c?.value?.toString() ?? '')
            .join(' ');
        expect(allCellTexts, contains('استرجاع جمعيات'));
      },
    );
  });
}

class _DelayedPayoutGamaeyaRepository extends GamaeyaRepositoryImpl {
  _DelayedPayoutGamaeyaRepository(
    super.db,
    this._delegate, {
    required this.onReceivePayout,
  });

  final GamaeyaRepositoryImpl _delegate;
  final Future<int> Function(int gamaeyaId) onReceivePayout;
  int receivePayoutCalls = 0;

  @override
  Stream<GamaeyaItem?> watchGamaeyaById(int id) =>
      _delegate.watchGamaeyaById(id);

  @override
  Stream<List<GamaeyaPaymentItem>> watchPaymentsForGamaeya(int gamaeyaId) =>
      _delegate.watchPaymentsForGamaeya(gamaeyaId);

  @override
  Future<int> receivePayout({required int gamaeyaId, DateTime? receivedAt}) {
    receivePayoutCalls++;
    return onReceivePayout(gamaeyaId);
  }
}

class _CompleterGetMonthRemainingUseCase extends GetMonthRemainingUseCase {
  _CompleterGetMonthRemainingUseCase(super.repository, this._waiter);

  final Future<MonthRemaining> Function() _waiter;
  int calls = 0;

  @override
  Future<MonthRemaining> call(String yearMonth) async {
    calls++;
    return _waiter();
  }
}
