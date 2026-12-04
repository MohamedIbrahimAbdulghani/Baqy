import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../data/repositories/expected_income_repository_impl.dart';
import '../../domain/models/expected_income_plan.dart';
import '../../domain/models/expected_income_receipt.dart';
import '../../domain/models/expected_income_received_entry.dart';
import '../../domain/models/expected_income_upcoming_item.dart';
import '../../domain/models/expected_income_year_summary.dart';
import '../../domain/repositories/expected_income_repository.dart';
import '../../domain/utils/expected_income_calculator.dart';

enum AppointmentsSection {
  subscriptions,
  expectedIncome,
  gamaeya,
}

class AppointmentsSectionNotifier extends Notifier<AppointmentsSection> {
  @override
  AppointmentsSection build() => AppointmentsSection.subscriptions;

  void select(AppointmentsSection section) {
    state = section;
  }
}

final appointmentsSectionProvider =
    NotifierProvider<AppointmentsSectionNotifier, AppointmentsSection>(
  AppointmentsSectionNotifier.new,
);

/// Clock function used by expected-income providers so widget tests can fix the current Cairo date cleanly.
final expectedIncomeClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

class ExpectedIncomeSelectedYearNotifier extends Notifier<int> {
  @override
  int build() {
    final now = ref.watch(expectedIncomeClockProvider)();
    return ExpectedIncomeCalculator.nowInCairo(now).year;
  }

  void selectYear(int year) {
    final now = ref.read(expectedIncomeClockProvider)();
    final currentYear = ExpectedIncomeCalculator.nowInCairo(now).year;
    if (year > currentYear) return;
    state = year;
  }
}

final expectedIncomeSelectedYearProvider =
    NotifierProvider<ExpectedIncomeSelectedYearNotifier, int>(
  ExpectedIncomeSelectedYearNotifier.new,
);

final expectedIncomeRepositoryProvider = Provider<ExpectedIncomeRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(expectedIncomeClockProvider);
  return ExpectedIncomeRepositoryImpl(db, clock: clock);
});

final expectedIncomePlansStreamProvider =
    StreamProvider<List<ExpectedIncomePlan>>((ref) {
  final repo = ref.watch(expectedIncomeRepositoryProvider);
  return repo.watchAllPlans(includeDeleted: true);
});

final expectedIncomeReceiptsStreamProvider =
    StreamProvider<List<ExpectedIncomeReceipt>>((ref) {
  final repo = ref.watch(expectedIncomeRepositoryProvider);
  return repo.watchAllReceipts();
});

final expectedIncomeReceiptEntriesStreamProvider =
    StreamProvider<List<ExpectedIncomeReceivedEntry>>((ref) {
  final repo = ref.watch(expectedIncomeRepositoryProvider);
  return repo.watchReceiptEntries();
});

final expectedIncomeAvailableYearsProvider = Provider<List<int>>((ref) {
  final receipts = ref.watch(expectedIncomeReceiptsStreamProvider).value ?? const [];
  final now = ref.watch(expectedIncomeClockProvider)();
  return ExpectedIncomeCalculator.availableYears(
    receipts: receipts,
    now: now,
  );
});

final expectedIncomeUpcomingProvider =
    Provider<AsyncValue<List<ExpectedIncomeUpcomingItem>>>((ref) {
  final plansAsync = ref.watch(expectedIncomePlansStreamProvider);
  final receiptsAsync = ref.watch(expectedIncomeReceiptsStreamProvider);
  final selectedYear = ref.watch(expectedIncomeSelectedYearProvider);
  final now = ref.watch(expectedIncomeClockProvider)();

  if (plansAsync is AsyncLoading || receiptsAsync is AsyncLoading) {
    if (!plansAsync.hasValue || !receiptsAsync.hasValue) {
      return const AsyncLoading();
    }
  }
  if (plansAsync.hasError) {
    return AsyncError(plansAsync.error!, plansAsync.stackTrace!);
  }
  if (receiptsAsync.hasError) {
    return AsyncError(receiptsAsync.error!, receiptsAsync.stackTrace!);
  }

  final plans = plansAsync.value ?? const [];
  final receipts = receiptsAsync.value ?? const [];
  return AsyncData(
    ExpectedIncomeCalculator.buildUpcomingList(
      plans: plans,
      receipts: receipts,
      now: now,
      targetYear: selectedYear,
    ),
  );
});

final expectedIncomeYearSummaryProvider =
    Provider.family<AsyncValue<ExpectedIncomeYearSummary>, int>((ref, year) {
  final plansAsync = ref.watch(expectedIncomePlansStreamProvider);
  final receiptsAsync = ref.watch(expectedIncomeReceiptsStreamProvider);

  if (plansAsync is AsyncLoading || receiptsAsync is AsyncLoading) {
    if (!plansAsync.hasValue || !receiptsAsync.hasValue) {
      return const AsyncLoading();
    }
  }
  if (plansAsync.hasError) {
    return AsyncError(plansAsync.error!, plansAsync.stackTrace!);
  }
  if (receiptsAsync.hasError) {
    return AsyncError(receiptsAsync.error!, receiptsAsync.stackTrace!);
  }

  final plans = plansAsync.value ?? const [];
  final receipts = receiptsAsync.value ?? const [];
  return AsyncData(
    ExpectedIncomeCalculator.calculateYearSummary(
      year: year,
      plans: plans,
      receipts: receipts,
    ),
  );
});
