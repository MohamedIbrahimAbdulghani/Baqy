import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/theme/app_theme.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/home/presentation/widgets/month_selector_popup.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepositoryImpl repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ExpenseRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'tapping 2027 from 2026 activates current Jan 2027 even before 2027 data exists',
    (tester) async {
      await repo.setMonthBudget(yearMonth: '2026-12', amount: 500000);

      (int, int)? picked;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.lightTheme,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: MonthSelectorPopup(
                selectedYear: 2026,
                selectedMonth: 12,
                availableYears: const [2026, 2027],
                monthsWithData: const {12},
                clock: () => DateTime(2027, 1, 15, 10, 0),
                onClose: () {},
                onSelectMonth: (y, m) => picked = (y, m),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to year 2027
      await tester.tap(find.text('٢٠٢٧'));
      await tester.pumpAndSettle();

      // Current month (يناير 2027) is immediately active and tappable
      await tester.tap(find.text('يناير'));
      await tester.pumpAndSettle();

      expect(picked, equals((2027, 1)));
    },
  );

  testWidgets(
    'tapping 2027 loads 2027 monthsWithData instead of stale 2026 months',
    (tester) async {
      await repo.setMonthBudget(yearMonth: '2026-12', amount: 500000);
      await repo.setMonthBudget(yearMonth: '2027-02', amount: 600000);

      (int, int)? picked;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.lightTheme,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: MonthSelectorPopup(
                selectedYear: 2026,
                selectedMonth: 12,
                availableYears: const [2026, 2027],
                monthsWithData: const {12},
                clock: () => DateTime(2027, 3, 5, 12, 0),
                onClose: () {},
                onSelectMonth: (y, m) => picked = (y, m),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('٢٠٢٧'));
      await tester.pumpAndSettle();

      // Tapping December (which only had data in 2026 and is future in March 2027) must NOT trigger
      await tester.tap(find.text('ديسمبر'));
      await tester.pumpAndSettle();
      expect(picked, isNull);

      // Tapping January (no data in 2027) must NOT trigger
      await tester.tap(find.text('يناير'));
      await tester.pumpAndSettle();
      expect(picked, isNull);

      // Tapping February (has budget in 2027) MUST trigger (2027, 2)
      await tester.tap(find.text('فبراير'));
      await tester.pumpAndSettle();
      expect(picked, equals((2027, 2)));
    },
  );

  testWidgets(
    'future year (2027) is hidden and blocked while device clock is 2026',
    (tester) async {
      await repo.setMonthBudget(yearMonth: '2026-12', amount: 500000);
      await repo.setMonthBudget(yearMonth: '2027-01', amount: 700000);

      // Repository itself must not expose future years above currentYear
      final yearsIn2026 = await repo.getYearsWithData(currentYear: 2026);
      expect(yearsIn2026, equals([2026]));

      (int, int)? picked;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.lightTheme,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: MonthSelectorPopup(
                selectedYear: 2026,
                selectedMonth: 12,
                availableYears: const [2026, 2027],
                monthsWithData: const {12},
                clock: () => DateTime(2026, 12, 1, 16, 47),
                onClose: () {},
                onSelectMonth: (y, m) => picked = (y, m),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 2027 must NOT even appear while in 2026
      expect(find.text('٢٠٢٦'), findsOneWidget);
      expect(find.text('٢٠٢٧'), findsNothing);
      expect(picked, isNull);
    },
  );

  testWidgets(
    'when device clock changes to 2028, 2028 appears and opens cleanly',
    (tester) async {
      await repo.setMonthBudget(yearMonth: '2026-12', amount: 500000);

      final yearsIn2028 = await repo.getYearsWithData(currentYear: 2028);
      expect(yearsIn2028, equals([2026, 2028]));

      (int, int)? picked;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.lightTheme,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: MonthSelectorPopup(
                selectedYear: 2026,
                selectedMonth: 12,
                availableYears: yearsIn2028,
                monthsWithData: const {12},
                clock: () => DateTime(2028, 2, 10, 12, 0),
                onClose: () {},
                onSelectMonth: (y, m) => picked = (y, m),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('٢٠٢٨'));
      await tester.pumpAndSettle();

      // Current month in 2028 (فبراير ٢٠٢٨) is active and opens
      await tester.tap(find.text('فبراير'));
      await tester.pumpAndSettle();
      expect(picked, equals((2028, 2)));
    },
  );
}
