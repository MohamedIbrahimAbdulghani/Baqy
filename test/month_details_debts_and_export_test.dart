import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/number_formatter.dart';
import 'package:baqy/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:baqy/features/debts/domain/models/debt_item.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/excel_export_service.dart';
import 'package:baqy/features/expenses/data/services/pdf_export_service.dart';
import 'package:baqy/features/expenses/domain/usecases/build_month_export_data_usecase.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/expenses/presentation/screens/month_details_screen.dart';
import 'package:baqy/features/shell/presentation/providers/tab_provider.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  @override
  Future<void> rescheduleDebts(List<DebtItem> debts) async {}

  @override
  Future<void> cancelDebtNotification(int debtId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Uint8List cairoRegularBytes;
  late Uint8List cairoBoldBytes;

  final Map<String, String> testLabels = {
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
    'exportTypeExpense': 'مصروف',
    'exportTypeIncome': 'دخل',
    'exportTypeSaving': 'تحويش',
    'exportPageOf': 'صفحة {current} من {total}',
    'daySaturday': 'السبت',
    'daySunday': 'الأحد',
    'dayMonday': 'الاثنين',
    'dayTuesday': 'الثلاثاء',
    'dayWednesday': 'الأربعاء',
    'dayThursday': 'الخميس',
    'dayFriday': 'الجمعة',
    'debtMovementCardTitle': 'حركة الديون',
    'debtSummaryLent': 'سلّفت',
    'debtSummaryBorrowed': 'استلفت',
    'debtSummaryRepaid': 'سدّدت',
    'debtSummaryReceivedBack': 'اتسدّد لي',
    'debtSummaryNet': 'الصافي',
    'monthMoneySummaryTitle': 'فلوسك الشهر ده',
    'totalBudget': 'الميزانية',
    'spent': 'صرفت',
    'remaining': 'المتبقي',
  };

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    cairoRegularBytes = File('assets/fonts/Cairo-Regular.ttf').readAsBytesSync();
    cairoBoldBytes = File('assets/fonts/Cairo-Bold.ttf').readAsBytesSync();
  });

  group('Month Details Debt Summary & Export Tests', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late ExpenseRepositoryImpl expenseRepo;
    late DebtRepositoryImpl debtRepo;

    const String targetYm = '2026-08';

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      NumberFormatter.currentLocaleCode = 'ar';
      db = AppDatabase(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      NotificationService.testInstance = fakeNotif;
      expenseRepo = ExpenseRepositoryImpl(db);
      debtRepo = DebtRepositoryImpl(db, fakeNotif);
    });

    tearDown(() async {
      await db.close();
    });

    Future<void> seedScenario({
      required String yearMonth,
      int budgetEgp = 10000,
      int expenseEgp = 2000,
      int lentEgp = 300,
      int borrowedEgp = 500,
      int repaidEgp = 200,
      int receivedBackEgp = 100,
    }) async {
      final parts = yearMonth.split('-');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final cairoLoc = tz.getLocation('Africa/Cairo');
      final midMonth = tz.TZDateTime(cairoLoc, year, month, 10, 14, 0).toUtc();

      await expenseRepo.setMonthBudget(
        yearMonth: yearMonth,
        amount: budgetEgp * 100,
      );

      if (expenseEgp > 0) {
        final cats = await expenseRepo.getCategories();
        final food = cats.firstWhere((c) => c.name == 'أكل');
        await expenseRepo.addTransaction(
          amount: expenseEgp * 100,
          description: 'مصاريف أكل',
          categoryId: food.id,
          kind: 'expense',
          source: 'text',
          createdAt: midMonth,
        );
      }

      if (lentEgp > 0 || receivedBackEgp > 0) {
        final owedId = await debtRepo.addDebt(
          personName: 'أحمد',
          totalAmount: (lentEgp > 0 ? lentEgp : receivedBackEgp) * 100,
          direction: 'owed',
        );
        await (db.update(db.debts)..where((t) => t.id.equals(owedId))).write(
          DebtsCompanion(createdAt: Value(midMonth)),
        );
        if (receivedBackEgp > 0) {
          await debtRepo.recordPayment(
            debtId: owedId,
            amount: receivedBackEgp * 100,
            paidAt: midMonth.add(const Duration(hours: 1)),
          );
        }
      }

      if (borrowedEgp > 0 || repaidEgp > 0) {
        final oweId = await debtRepo.addDebt(
          personName: 'كريم',
          totalAmount: (borrowedEgp > 0 ? borrowedEgp : repaidEgp) * 100,
          direction: 'owe',
        );
        await (db.update(db.debts)..where((t) => t.id.equals(oweId))).write(
          DebtsCompanion(createdAt: Value(midMonth)),
        );
        if (repaidEgp > 0) {
          await debtRepo.recordPayment(
            debtId: oweId,
            amount: repaidEgp * 100,
            paidAt: midMonth.add(const Duration(hours: 2)),
          );
        }
      }
    }

    Widget buildTestApp({
      required ProviderContainer container,
      required String yearMonth,
    }) {
      final router = GoRouter(
        initialLocation: '/main',
        routes: [
          GoRoute(
            path: '/main',
            builder: (context, state) => Scaffold(
              body: Column(
                children: [
                  const Text('MAIN_SHELL'),
                  ElevatedButton(
                    onPressed: () =>
                        context.push('/month-details', extra: yearMonth),
                    child: const Text('OPEN_DETAILS'),
                  ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: '/month-details',
            builder: (context, state) => MonthDetailsScreen(
              initialYearMonth: state.extra as String? ?? yearMonth,
            ),
          ),
        ],
      );

      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      );
    }

    testWidgets(
      '1. Full scenario (budget 10000, spent 2000, lent 300, borrowed 500, repaid 200, received back 100): matches home remaining & navigates to debts tab',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await seedScenario(yearMonth: targetYm);

        final homeRemaining = await expenseRepo.getRemainingOfMonth(targetYm);
        expect(homeRemaining.expenses, equals(2000 * 100));
        expect(homeRemaining.debtLent, equals(300 * 100));
        expect(homeRemaining.debtBorrowed, equals(500 * 100));
        expect(homeRemaining.debtRepaidByMe, equals(200 * 100));
        expect(homeRemaining.debtReceivedBack, equals(100 * 100));
        expect(homeRemaining.debtNet, equals(100 * 100));
        expect(homeRemaining.remaining, equals(8100 * 100));

        // Charts / category totals remain completely unchanged (no debt transactions mixed in)
        final catTotals = await expenseRepo.getTotalsPerCategoryPerMonth(targetYm);
        final sumCategories = catTotals.fold<int>(0, (s, c) => s + c.totalAmount);
        expect(sumCategories, equals(2000 * 100));

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          buildTestApp(container: container, yearMonth: targetYm),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OPEN_DETAILS'));
        await tester.pumpAndSettle();

        // Debt movement card + 4 lines + net
        expect(find.text('حركة الديون'), findsNWidgets(2)); // card title + summary row
        expect(find.text('سلّفت'), findsOneWidget);
        expect(find.text('-٣٠٠ جنيه'), findsOneWidget);
        expect(find.text('استلفت'), findsOneWidget);
        expect(find.text('+٥٠٠ جنيه'), findsOneWidget);
        expect(find.text('سدّدت'), findsOneWidget);
        expect(find.text('-٢٠٠ جنيه'), findsOneWidget);
        expect(find.text('اتسدّد لي'), findsOneWidget);
        expect(find.text('الصافي'), findsOneWidget);
        expect(find.text('+١٠٠ جنيه'), findsNWidgets(3)); // اتسدّد لي, الصافي, حركة الديون in summary

        // "فلوسك الشهر ده" summary card
        expect(find.text('فلوسك الشهر ده'), findsOneWidget);
        expect(find.text('الميزانية'), findsOneWidget);
        expect(find.text('١٠,٠٠٠ جنيه'), findsOneWidget);
        expect(find.text('صرفت'), findsOneWidget);
        expect(find.text('-٢,٠٠٠ جنيه'), findsOneWidget);
        expect(find.text('المتبقي'), findsOneWidget);
        expect(find.text('٨,١٠٠ جنيه'), findsOneWidget);

        // Tap the debt card -> opens debts tab (index 3) and pops back to /main
        await tester.tap(find.text('الصافي'));
        await tester.pumpAndSettle();

        expect(container.read(tabIndexProvider), equals(3));
        expect(find.text('MAIN_SHELL'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Month without debts hides both حركة الديون card and حركة الديون summary line',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await seedScenario(
          yearMonth: targetYm,
          lentEgp: 0,
          borrowedEgp: 0,
          repaidEgp: 0,
          receivedBackEgp: 0,
        );

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          buildTestApp(container: container, yearMonth: targetYm),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OPEN_DETAILS'));
        await tester.pumpAndSettle();

        expect(find.text('حركة الديون'), findsNothing);
        expect(find.text('الصافي'), findsNothing);
        expect(find.text('فلوسك الشهر ده'), findsOneWidget);
        expect(find.text('١٠,٠٠٠ جنيه'), findsOneWidget);
        expect(find.text('-٢,٠٠٠ جنيه'), findsOneWidget);
        expect(find.text('٨,٠٠٠ جنيه'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Zero debt movement lines are hidden while non-zero lines & net are shown',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await seedScenario(
          yearMonth: targetYm,
          lentEgp: 300,
          borrowedEgp: 500,
          repaidEgp: 0,
          receivedBackEgp: 0,
        );

        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          buildTestApp(container: container, yearMonth: targetYm),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OPEN_DETAILS'));
        await tester.pumpAndSettle();

        expect(find.text('سلّفت'), findsOneWidget);
        expect(find.text('استلفت'), findsOneWidget);
        expect(find.text('سدّدت'), findsNothing);
        expect(find.text('اتسدّد لي'), findsNothing);
        expect(find.text('الصافي'), findsOneWidget);
        expect(find.text('+٢٠٠ جنيه'), findsNWidgets(2));
        expect(find.text('٨,٢٠٠ جنيه'), findsOneWidget);
      },
    );

    test('4. Debt movements in another month (including Cairo midnight boundaries) are not counted', () async {
      await seedScenario(
        yearMonth: targetYm,
        lentEgp: 0,
        borrowedEgp: 0,
        repaidEgp: 0,
        receivedBackEgp: 0,
      );

      final cairoLoc = tz.getLocation('Africa/Cairo');
      // Last moment of previous month (2026-07-31 23:55 Cairo = 20:55 UTC in DST/UTC+3)
      final prevMonthBoundary = tz.TZDateTime(cairoLoc, 2026, 7, 31, 23, 55).toUtc();
      // First moment of next month (2026-09-01 00:05 Cairo)
      final nextMonthBoundary = tz.TZDateTime(cairoLoc, 2026, 9, 1, 0, 5).toUtc();

      await db.into(db.debts).insert(
            DebtsCompanion.insert(
              personName: 'سابق',
              totalAmount: 900 * 100,
              direction: 'owe',
              createdAt: prevMonthBoundary,
            ),
          );
      await db.into(db.debts).insert(
            DebtsCompanion.insert(
              personName: 'تالي',
              totalAmount: 700 * 100,
              direction: 'owed',
              createdAt: nextMonthBoundary,
            ),
          );

      final targetRem = await expenseRepo.getRemainingOfMonth(targetYm);
      expect(targetRem.hasDebtMovement, isFalse);
      expect(targetRem.debtNet, equals(0));
      expect(targetRem.remaining, equals(8000 * 100));
    });

    test('5. PDF and Excel exports have separate debt section & unchanged expense totals', () async {
      await seedScenario(yearMonth: targetYm);

      final buildExport = BuildMonthExportDataUseCase(expenseRepo);
      final data = await buildExport(
        yearMonth: targetYm,
        formatDayName: (_) => 'الاثنين',
        formatTime: (_) => '14:00',
        typeExpenseLabel: 'مصروف',
        typeIncomeLabel: 'دخل',
        typeSavingLabel: 'تحويش',
        monthTitle: 'أغسطس ٢٠٢٦',
      );

      expect(data, isNotNull);
      expect(data!.expenses, equals(2000 * 100));
      expect(data.remaining, equals(8100 * 100));
      expect(data.operationsCount, equals(1)); // Debt movements NOT in operations
      expect(data.debtLent, equals(300 * 100));
      expect(data.debtBorrowed, equals(500 * 100));
      expect(data.debtRepaidByMe, equals(200 * 100));
      expect(data.debtReceivedBack, equals(100 * 100));
      expect(data.debtNet, equals(100 * 100));

      // Verify Excel structure
      final excelBytes = ExcelExportService.generate(
        data: data,
        labels: testLabels,
      );
      final excel = Excel.decodeBytes(excelBytes);
      final summarySheet = excel.tables['ملخص']!;
      final opsSheet = excel.tables['العمليات']!;

      // Operations sheet Grand Total (row index 3: title=0, header=1, 1 tx=2, total=3) stays 2000.0
      final opsTotalLabel = opsSheet.rows[3][0]?.value;
      expect((opsTotalLabel as TextCellValue).value.text, equals('الإجمالي العام'));
      final opsTotalVal = opsSheet.rows[3][6]?.value;
      final opsTotalNum = opsTotalVal is DoubleCellValue
          ? opsTotalVal.value
          : (opsTotalVal as IntCellValue).value.toDouble();
      expect(opsTotalNum, equals(2000.0));

      // Separate "حركة الديون" section exists AFTER operations table on opsSheet & summarySheet
      bool foundOpsDebtSection = false;
      bool foundOpsNet100 = false;
      for (var r = 4; r < opsSheet.rows.length; r++) {
        final col0 = opsSheet.rows[r][0]?.value;
        final col1 = opsSheet.rows[r][1]?.value;
        if (col0 is TextCellValue && col0.value.text == 'حركة الديون') {
          foundOpsDebtSection = true;
        }
        final col1Num = col1 is DoubleCellValue
            ? col1.value
            : (col1 is IntCellValue ? col1.value.toDouble() : null);
        if (col0 is TextCellValue &&
            col0.value.text == 'الصافي' &&
            col1Num == 100.0) {
          foundOpsNet100 = true;
        }
      }
      expect(foundOpsDebtSection, isTrue);
      expect(foundOpsNet100, isTrue);

      bool foundSummaryMoneySection = false;
      bool foundSummaryDebtSection = false;
      for (final row in summarySheet.rows) {
        final col0 = row.isNotEmpty ? row[0]?.value : null;
        if (col0 is TextCellValue && col0.value.text == 'فلوسك الشهر ده') {
          foundSummaryMoneySection = true;
        }
        if (col0 is TextCellValue && col0.value.text == 'حركة الديون') {
          foundSummaryDebtSection = true;
        }
      }
      expect(foundSummaryMoneySection, isTrue);
      expect(foundSummaryDebtSection, isTrue);

      // Verify PDF generation succeeds cleanly with valid PDF header
      final pdfBytes = await PdfExportService.generate(
        data: data,
        fontRegularBytes: cairoRegularBytes,
        fontBoldBytes: cairoBoldBytes,
        labels: testLabels,
        isArabic: true,
      );
      expect(pdfBytes, isNotEmpty);
      expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), equals('%PDF-'));
    });

    test('6. ARB files app_ar.arb and app_en.arb contain identical keys', () {
      final arMap = jsonDecode(File('lib/l10n/app_ar.arb').readAsStringSync())
          as Map<String, dynamic>;
      final enMap = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
          as Map<String, dynamic>;

      final arKeys = arMap.keys.where((k) => !k.startsWith('@')).toSet();
      final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();
      expect(arKeys, equals(enKeys));
    });
  });
}
