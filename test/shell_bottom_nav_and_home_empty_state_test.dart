import 'package:baqy/core/constants/app_dimensions.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/routing/app_router.dart';
import 'package:baqy/core/theme/app_theme.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/expenses/presentation/widgets/month_rollover_dialog.dart';
import 'package:baqy/features/goals/domain/models/goal_item.dart';
import 'package:baqy/features/goals/presentation/providers/goal_providers.dart';
import 'package:baqy/features/home/presentation/widgets/home_speed_dial_fab.dart';
import 'package:baqy/features/shell/presentation/widgets/custom_bottom_nav_bar.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/firebase_test_overrides.dart';

class _FakeSelectedYearMonthNotifier extends SelectedYearMonthNotifier {
  _FakeSelectedYearMonthNotifier(this._initial);
  final String _initial;

  @override
  String build() => _initial;
}

void main() {
  group('Shell Bottom Nav Inset & Home Empty State Tests', () {
    late AppDatabase db;
    late ExpenseRepositoryImpl repository;

    setUp(() {
      setUpFirebaseTestEnvironment();
      MonthRolloverHelper.resetSession();
      db = AppDatabase(NativeDatabase.memory());
      repository = ExpenseRepositoryImpl(db);
    });

    tearDown(() async {
      tearDownFirebaseTestEnvironment();
      await db.close();
    });

    Widget createTestApp({required String initialMonth}) {
      return ProviderScope(
        overrides: [
          ...firebaseTestOverrides(db: db),
          appDatabaseProvider.overrideWithValue(db),
          expenseRepositoryProvider.overrideWithValue(repository),
          goalsStreamProvider.overrideWith((ref) => Stream.value(<GoalItem>[])),
          selectedYearMonthProvider
              .overrideWith(() => _FakeSelectedYearMonthNotifier(initialMonth)),
        ],
        child: MaterialApp.router(
          routerConfig: appRouter,
          locale: const Locale('ar'),
          theme: AppTheme.lightTheme,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      );
    }

    testWidgets(
      'Bottom nav bar respects 48dp bottom system inset and keeps tab labels and FAB gap intact',
      (WidgetTester tester) async {
        final now = DateTime.now();
        final currentYm = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await repository.setMonthBudget(yearMonth: currentYm, amount: 1000000);

        const Size screenSize = Size(360, 760);
        const double simulatedBottomInset = 48.0;

        tester.view.physicalSize = screenSize;
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewPadding = const FakeViewPadding(bottom: simulatedBottomInset);
        tester.view.padding = const FakeViewPadding(bottom: simulatedBottomInset);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetPadding);

        await tester.pumpWidget(createTestApp(initialMonth: currentYm));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        final navBarRect = tester.getRect(find.byType(CustomBottomNavBar));
        final fabRect = tester.getRect(find.byType(HomeSpeedDialFab));

        // Nav bar height expands by the 48dp system inset
        expect(
          navBarRect.height,
          closeTo(AppDimensions.bottomBarHeight + simulatedBottomInset, 0.5),
        );

        // Every tab label sits completely above the 48dp system navigation bar
        final double systemNavTop = screenSize.height - simulatedBottomInset;
        for (final label in ['الرئيسية', 'الأهداف', 'المواعيد', 'الديون']) {
          final labelRect = tester.getRect(find.text(label));
          expect(labelRect.bottom, lessThanOrEqualTo(systemNavTop));
          expect(labelRect.top, greaterThanOrEqualTo(navBarRect.top));
        }

        // FAB sits above the nav bar with the exact configured gap
        expect(
          navBarRect.top - fabRect.bottom,
          closeTo(AppDimensions.fabBottomGap, 0.5),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'Home empty-state text is not overlapped by "+" button on a 360dp wide screen',
      (WidgetTester tester) async {
        final now = DateTime.now();
        final currentYm = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
        await repository.setMonthBudget(yearMonth: currentYm, amount: 1000000);

        const Size screenSize = Size(360, 720);
        const double simulatedBottomInset = 48.0;

        tester.view.physicalSize = screenSize;
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewPadding = const FakeViewPadding(bottom: simulatedBottomInset);
        tester.view.padding = const FakeViewPadding(bottom: simulatedBottomInset);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetPadding);

        await tester.pumpWidget(createTestApp(initialMonth: currentYm));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        final emptyTitleFinder = find.text('لسه مبدأتش مصاريفك الشهر ده');
        expect(emptyTitleFinder, findsOneWidget);

        final scrollableFinder = find.byType(SingleChildScrollView).first;
        await tester.drag(scrollableFinder, const Offset(0, -400));
        await tester.pumpAndSettle();

        final Rect emptyTitleRect = tester.getRect(emptyTitleFinder);
        final Rect fabRect = tester.getRect(find.byType(HomeSpeedDialFab));

        expect(emptyTitleRect.overlaps(fabRect), isFalse);
        expect(emptyTitleRect.bottom, lessThanOrEqualTo(fabRect.top));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  });
}
