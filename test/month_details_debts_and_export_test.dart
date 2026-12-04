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
import 'package:baqy/features/expenses/domain/models/month_export_data.dart';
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
      '1. Full scenario (lent 300, borrowed 500, repaid 200, received back 100): net +100, 4 movements, old cards gone, expand/collapse & navigate to debts tab',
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
        expect(homeRemaining.debtMovementCount, equals(4));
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

        // Old "فلوسك الشهر ده" summary card no longer renders anywhere on MonthDetailsScreen
        expect(find.text('فلوسك الشهر ده'), findsNothing);

        // Closed state: ONE "حركة الديون" row-card with 4-movement subtitle & +100 net
        expect(find.text('حركة الديون'), findsOneWidget);
        expect(
          find.text('٤ حركات · مش داخلة في إجمالي المصاريف'),
          findsOneWidget,
        );
        expect(find.text('+١٠٠ جنيه'), findsOneWidget);
        expect(find.text('سلّفت'), findsNothing);
        expect(find.text('استلفت'), findsNothing);
        expect(find.text('سدّدت'), findsNothing);
        expect(find.text('اتسدّد لي'), findsNothing);
        expect(find.text('الصافي'), findsNothing);
        expect(find.text('افتح صفحة الديون'), findsNothing);

        // Tap row header to expand in place
        await tester.tap(find.text('حركة الديون'));
        await tester.pumpAndSettle();

        expect(find.text('سلّفت'), findsOneWidget);
        expect(find.text('-٣٠٠ جنيه'), findsOneWidget);
        expect(find.text('استلفت'), findsOneWidget);
        expect(find.text('+٥٠٠ جنيه'), findsOneWidget);
        expect(find.text('سدّدت'), findsOneWidget);
        expect(find.text('-٢٠٠ جنيه'), findsOneWidget);
        expect(find.text('اتسدّد لي'), findsOneWidget);
        expect(find.text('الصافي'), findsOneWidget);
        expect(find.text('+١٠٠ جنيه'), findsNWidgets(3)); // header, اتسدّد لي, الصافي
        expect(find.text('افتح صفحة الديون'), findsOneWidget);

        // Tap row header again to collapse in place
        await tester.tap(find.text('حركة الديون'));
        await tester.pumpAndSettle();

        expect(find.text('سلّفت'), findsNothing);
        expect(find.text('الصافي'), findsNothing);
        expect(find.text('افتح صفحة الديون'), findsNothing);

        // Expand again and tap "افتح صفحة الديون" -> opens debts tab (index 3) and pops back to /main
        await tester.tap(find.text('حركة الديون'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('افتح صفحة الديون'));
        await tester.pumpAndSettle();

        expect(container.read(tabIndexProvider), equals(3));
        expect(find.text('MAIN_SHELL'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Month without debts hides حركة الديون row and old summary card',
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
        expect(find.text('فلوسك الشهر ده'), findsNothing);
        expect(find.text('افتح صفحة الديون'), findsNothing);
        expect(find.text('مصاريف شهر أغسطس'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Zero debt movement lines stay hidden while non-zero lines, dual Arabic subtitle & net show when expanded',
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

        expect(
          find.text('حركتان · مش داخلة في إجمالي المصاريف'),
          findsOneWidget,
        );

        await tester.tap(find.text('حركة الديون'));
        await tester.pumpAndSettle();

        expect(find.text('سلّفت'), findsOneWidget);
        expect(find.text('استلفت'), findsOneWidget);
        expect(find.text('سدّدت'), findsNothing);
        expect(find.text('اتسدّد لي'), findsNothing);
        expect(find.text('الصافي'), findsOneWidget);
        expect(find.text('+٢٠٠ جنيه'), findsNWidgets(2));
        expect(find.text('افتح صفحة الديون'), findsOneWidget);
      },
    );

    testWidgets(
      '3b. Single debt movement displays singular Arabic subtitle',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await seedScenario(
          yearMonth: targetYm,
          lentEgp: 0,
          borrowedEgp: 250,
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

        expect(
          find.text('حركة واحدة · مش داخلة في إجمالي المصاريف'),
          findsOneWidget,
        );
        expect(find.text('+٢٥٠ جنيه'), findsOneWidget);
      },
    );

    test('4. Cairo midnight boundaries (00:30 Cairo on the 1st) and archived debts count correctly', () async {
      await seedScenario(
        yearMonth: targetYm,
        lentEgp: 0,
        borrowedEgp: 0,
        repaidEgp: 0,
        receivedBackEgp: 0,
      );

      final cairoLoc = tz.getLocation('Africa/Cairo');
      // Last moment of previous month (2026-07-31 23:55 Cairo) -> excluded
      final prevMonthBoundary = tz.TZDateTime(cairoLoc, 2026, 7, 31, 23, 55).toUtc();
      // First moment of next month (2026-09-01 00:05 Cairo) -> excluded
      final nextMonthBoundary = tz.TZDateTime(cairoLoc, 2026, 9, 1, 0, 5).toUtc();
      // Early first day of target month (2026-08-01 00:30 Cairo) -> INCLUDED in targetYm
      final startOfTargetMonth = tz.TZDateTime(cairoLoc, 2026, 8, 1, 0, 30).toUtc();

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

      // Debt at 00:30 Cairo on the 1st, fully repaid -> archived = true, still counts!
      final archivedDebtId = await debtRepo.addDebt(
        personName: 'مؤرشف',
        totalAmount: 400 * 100,
        direction: 'owed',
      );
      await (db.update(db.debts)..where((t) => t.id.equals(archivedDebtId))).write(
        DebtsCompanion(createdAt: Value(startOfTargetMonth)),
      );
      await debtRepo.recordPayment(
        debtId: archivedDebtId,
        amount: 400 * 100,
        paidAt: startOfTargetMonth.add(const Duration(hours: 1)),
      );
      final archivedRow = await (db.select(db.debts)
            ..where((t) => t.id.equals(archivedDebtId)))
          .getSingle();
      expect(archivedRow.archived, isTrue);

      final targetRem = await expenseRepo.getRemainingOfMonth(targetYm);
      expect(targetRem.hasDebtMovement, isTrue);
      expect(targetRem.debtLent, equals(400 * 100));
      expect(targetRem.debtReceivedBack, equals(400 * 100));
      expect(targetRem.debtNet, equals(0));
      expect(targetRem.debtMovementCount, equals(2));
      expect(targetRem.expenses, equals(2000 * 100));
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

      // Separate "حركة الديون" section exists ONCE on opsSheet only (NOT on summarySheet),
      // and "فلوسك الشهر ده" does NOT appear anywhere in Excel.
      int opsDebtSectionCount = 0;
      bool foundOpsNet100 = false;
      bool foundOpsMoneySummary = false;
      for (var r = 0; r < opsSheet.rows.length; r++) {
        for (final cell in opsSheet.rows[r]) {
          final val = cell?.value;
          if (val is TextCellValue && val.value.text == 'فلوسك الشهر ده') {
            foundOpsMoneySummary = true;
          }
          if (val is TextCellValue && val.value.text == 'حركة الديون') {
            opsDebtSectionCount++;
          }
        }
        if (r >= 4) {
          final col0 = opsSheet.rows[r][0]?.value;
          final col1 = opsSheet.rows[r][1]?.value;
          final col1Num = col1 is DoubleCellValue
              ? col1.value
              : (col1 is IntCellValue ? col1.value.toDouble() : null);
          if (col0 is TextCellValue &&
              col0.value.text == 'الصافي' &&
              col1Num == 100.0) {
            foundOpsNet100 = true;
          }
        }
      }
      expect(foundOpsMoneySummary, isFalse);
      expect(opsDebtSectionCount, equals(1));
      expect(foundOpsNet100, isTrue);

      bool foundSummaryMoneySection = false;
      bool foundSummaryDebtSection = false;
      for (final row in summarySheet.rows) {
        for (final cell in row) {
          final val = cell?.value;
          if (val is TextCellValue && val.value.text == 'فلوسك الشهر ده') {
            foundSummaryMoneySection = true;
          }
          if (val is TextCellValue && val.value.text == 'حركة الديون') {
            foundSummaryDebtSection = true;
          }
        }
      }
      expect(foundSummaryMoneySection, isFalse);
      expect(foundSummaryDebtSection, isFalse);

      // Verify Arabic PDF generation succeeds cleanly with valid PDF header
      final pdfBytes = await PdfExportService.generate(
        data: data,
        fontRegularBytes: cairoRegularBytes,
        fontBoldBytes: cairoBoldBytes,
        labels: testLabels,
        isArabic: true,
      );
      expect(pdfBytes, isNotEmpty);
      expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), equals('%PDF-'));

      // Verify PDF content markers (with ASCII labels so ToUnicode maps 1:1):
      // 1) "فلوسك الشهر ده" (monthMoneySummaryTitle) is NOT rendered in PDF
      // 2) "ملخص الشهر" (exportSummaryTitle) IS rendered in PDF
      // 3) "حركة الديون" (debtMovementCardTitle) is rendered ONCE only (after expenses)
      final markerLabels = Map<String, String>.from(testLabels)
        ..['exportSummaryTitle'] = 'EXPORT_SUMMARY_MARKER'
        ..['monthMoneySummaryTitle'] = 'MONEY_SUMMARY_MARKER'
        ..['debtMovementCardTitle'] = 'DEBT_MOVEMENTS_MARKER';
      final markerPdfBytes = await PdfExportService.generate(
        data: data,
        fontRegularBytes: cairoRegularBytes,
        fontBoldBytes: cairoBoldBytes,
        labels: markerLabels,
        isArabic: false,
      );
      final extractedPdfText = _extractPdfText(markerPdfBytes);
      expect(extractedPdfText.contains('MONEY_SUMMARY_MARKER'), isFalse);
      expect('EXPORT_SUMMARY_MARKER'.allMatches(extractedPdfText).length, equals(1));
      expect('DEBT_MOVEMENTS_MARKER'.allMatches(extractedPdfText).length, equals(1));
    });

    test('5b. PDF export renders all amounts with commas and English digits (e.g. 100,000)', () async {
      final exportData = MonthExportData(
        yearMonth: '2026-12',
        monthTitle: 'ديسمبر ٢٠٢٦',
        expenses: 100000 * 100,
        income: 50000 * 100,
        budget: 200000 * 100,
        remaining: 150000 * 100,
        operationsCount: 1000,
        createdAt: DateTime(2026, 12, 2, 10, 30),
        categories: const [
          MonthExportCategory(
            categoryId: 1,
            name: 'CAT_A',
            colorHex: '#4E8B7A',
            totalAmount: 100000 * 100,
            transactionCount: 1000,
            percentage: 100.0,
          ),
        ],
        dailyExpenses: [
          MonthExportDay(
            dayNumber: 2,
            dayName: 'WED',
            date: DateTime(2026, 12, 2),
            totalAmount: 100000 * 100,
          ),
        ],
        transactions: [
          MonthExportTransaction(
            id: 1,
            dateText: '٢٠٢٦/١٢/٠٢',
            dayName: 'WED',
            timeText: '١٠:٣٠',
            categoryName: 'CAT_A',
            categoryColorHex: '#4E8B7A',
            description: 'ITEM_DESC',
            typeText: 'EXP',
            kind: 'expense',
            amount: 100000 * 100,
            createdAt: DateTime(2026, 12, 2, 10, 30),
          ),
        ],
      );

      final pdfBytes = await PdfExportService.generate(
        data: exportData,
        fontRegularBytes: cairoRegularBytes,
        fontBoldBytes: cairoBoldBytes,
        labels: const {
          'appTitle': 'BAQY',
          'currencyEgp': 'EGP',
          'exportCreatedAt': 'CREATED',
          'exportSummaryTitle': 'SUMMARY',
          'exportTotalExpenses': 'EXPENSES',
          'exportRemainingAmount': 'REMAINING',
          'exportMonthBudget': 'BUDGET',
          'exportTotalIncome': 'INCOME',
          'exportOperationsCount': 'COUNT',
          'exportChartCategoryExpenses': 'CAT_CHART',
          'exportChartDailyExpenses': 'DAILY_CHART',
          'exportChartCategoryPercentage': 'PCT_CHART',
          'exportColCategory': 'CAT',
          'exportColOperationsCount': 'OPS',
          'exportColTotal': 'TOTAL',
          'exportColPercentage': 'PCT',
          'exportSheetOperations': 'OPS_SHEET',
          'exportColDate': 'DATE',
          'exportColDay': 'DAY',
          'exportColTime': 'TIME',
          'exportColDescription': 'DESC',
          'exportColType': 'TYPE',
          'exportColAmount': 'AMOUNT',
          'exportPageOf': '{current}/{total}',
        },
        isArabic: true,
      );

      final text = _extractPdfText(pdfBytes);
      expect(text, contains('100,000'));
      expect(text, contains('200,000'));
      expect(text, contains('150,000'));
      expect(text, contains('1,000'));
      expect(text, contains('EGP'));
      expect(RegExp(r'[٠-٩]').hasMatch(text), isFalse);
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

String _extractPdfText(Uint8List pdfBytes) {
  final raw = latin1.decode(pdfBytes);

  // Map each PDF object number -> decompressed stream (if any) and header
  final objRegex = RegExp(
    r'(\d+)\s+0\s+obj\b([\s\S]*?)endobj',
  );
  final streamInObjRegex = RegExp(r'stream\r?\n([\s\S]*?)\r?\nendstream');

  final objHeaders = <int, String>{};
  final objStreams = <int, String>{};

  for (final m in objRegex.allMatches(raw)) {
    final objId = int.parse(m.group(1)!);
    final body = m.group(2)!;
    objHeaders[objId] = body;
    final sm = streamInObjRegex.firstMatch(body);
    if (sm != null) {
      final bytes = latin1.encode(sm.group(1)!);
      try {
        final inflated = zlib.decode(bytes);
        objStreams[objId] = utf8.decode(inflated, allowMalformed: true);
      } catch (_) {
        objStreams[objId] = utf8.decode(bytes, allowMalformed: true);
      }
    }
  }

  // Parse ToUnicode CMaps keyed by CMap object id
  final cmapsByObjId = <int, Map<int, String>>{};
  final bfCharRegex = RegExp(r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>');
  for (final entry in objStreams.entries) {
    final s = entry.value;
    if (!s.contains('beginbfchar')) continue;
    final map = <int, String>{};
    for (final m in bfCharRegex.allMatches(s)) {
      final gid = int.parse(m.group(1)!, radix: 16);
      final uniHex = m.group(2)!;
      final codeUnits = <int>[];
      for (var i = 0; i + 4 <= uniHex.length; i += 4) {
        codeUnits.add(int.parse(uniHex.substring(i, i + 4), radix: 16));
      }
      if (codeUnits.isNotEmpty) {
        map[gid] = String.fromCharCodes(codeUnits);
      }
    }
    cmapsByObjId[entry.key] = map;
  }

  // Map font object id -> ToUnicode CMap
  final cmapsByFontObjId = <int, Map<int, String>>{};
  final toUniRefRegex = RegExp(r'/ToUnicode\s+(\d+)\s+0\s+R');
  for (final entry in objHeaders.entries) {
    final tm = toUniRefRegex.firstMatch(entry.value);
    if (tm != null) {
      final cmapObjId = int.parse(tm.group(1)!);
      final cmap = cmapsByObjId[cmapObjId];
      if (cmap != null) {
        cmapsByFontObjId[entry.key] = cmap;
      }
    }
  }

  // Map resource font names (e.g. /F1 -> cmap)
  final cmapsByFontName = <String, Map<int, String>>{};
  final fontNameRefRegex = RegExp(r'/(F\d+)\s+(\d+)\s+0\s+R');
  for (final header in objHeaders.values) {
    for (final fm in fontNameRefRegex.allMatches(header)) {
      final fontName = fm.group(1)!;
      final fontObjId = int.parse(fm.group(2)!);
      final cmap = cmapsByFontObjId[fontObjId];
      if (cmap != null) {
        cmapsByFontName[fontName] = cmap;
      }
    }
  }

  final buf = StringBuffer();
  final tokenRegex = RegExp(r'/([A-Za-z0-9]+)\s+[-+\d.]+\s+Tf|<([0-9A-Fa-f]+)>');
  for (final s in objStreams.values) {
    if (!s.contains('BT') || s.contains('beginbfchar')) continue;
    Map<int, String>? activeCmap;
    for (final m in tokenRegex.allMatches(s)) {
      final fontName = m.group(1);
      if (fontName != null) {
        activeCmap = cmapsByFontName[fontName];
        continue;
      }
      final hex = m.group(2);
      if (hex != null && activeCmap != null) {
        final lineChars = <String>[];
        for (var i = 0; i + 4 <= hex.length; i += 4) {
          final gid = int.parse(hex.substring(i, i + 4), radix: 16);
          lineChars.add(activeCmap[gid] ?? '');
        }
        buf.writeln(lineChars.join());
      }
    }
  }
  return buf.toString();
}
