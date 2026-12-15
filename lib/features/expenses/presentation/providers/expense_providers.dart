import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart' show TableUpdate;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/voice_limits.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/voice_daily_limit_service.dart';
import '../../../../core/services/widget_recording_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../home/presentation/widgets/home_speed_dial_fab.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../../../core/utils/goal_icon_helper.dart';
import '../../../../core/widgets/insufficient_balance_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../data/services/audio_recording_service.dart';
import '../../data/services/gemini_expense_parser.dart';
import '../../data/services/speech_recognition_service.dart';
import '../../data/services/voice_timing_tracker.dart';
import '../../domain/parser/egyptian_expense_parser.dart';
import '../../domain/models/category_item.dart';
import '../../domain/models/category_total.dart';
import '../../domain/models/month_remaining.dart';
import '../../domain/models/parsed_expense.dart';
import '../../domain/models/transaction_item.dart';
import '../../domain/repositories/expense_repository.dart';
import '../widgets/gamaeya_chooser_bottom_sheet.dart';
import '../widgets/voice_expense_review_sheet.dart';
import '../../domain/usecases/process_voice_operations_usecase.dart';
import '../../../goals/data/repositories/goal_repository_impl.dart';
import '../../../goals/domain/parser/egyptian_goal_parser.dart';
import '../../../goals/presentation/providers/goal_providers.dart';
import '../../../gamaeya/domain/models/gamaeya_item.dart';
import '../../../gamaeya/presentation/providers/gamaeya_providers.dart';
import '../../domain/usecases/add_category_usecase.dart';
import '../../domain/usecases/add_expense_usecase.dart';
import '../../domain/usecases/archive_category_usecase.dart';
import '../../domain/usecases/build_month_export_data_usecase.dart';
import '../../domain/usecases/check_month_rollover_usecase.dart';
import '../../domain/usecases/execute_rollover_usecase.dart';
import '../../domain/usecases/delete_transaction_usecase.dart';
import '../../domain/usecases/get_category_totals_for_day_usecase.dart';
import '../../domain/usecases/get_category_totals_usecase.dart';
import '../../domain/usecases/get_category_transactions_for_day_usecase.dart';
import '../../domain/usecases/get_category_transactions_for_month_usecase.dart';
import '../../domain/usecases/get_categories_usecase.dart';
import '../../domain/usecases/get_daily_transactions_usecase.dart';
import '../../domain/usecases/get_last_transactions_for_month_usecase.dart';
import '../../domain/usecases/get_last_transactions_usecase.dart';
import '../../domain/usecases/get_latest_expense_day_for_month_usecase.dart';
import '../../domain/usecases/get_month_budget_usecase.dart';
import '../../domain/usecases/get_month_remaining_usecase.dart';
import '../../domain/usecases/get_months_with_data_usecase.dart';
import '../../domain/usecases/get_years_with_data_usecase.dart';
import '../../domain/usecases/has_expenses_before_usecase.dart';
import '../../domain/usecases/restore_transaction_usecase.dart';
import '../../domain/usecases/save_user_rule_usecase.dart';
import '../../domain/usecases/set_month_budget_usecase.dart';
import '../../domain/usecases/update_category_usecase.dart';
import '../../domain/usecases/update_transaction_usecase.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final activeDb = ref.watch(activeDatabaseProvider);
  if (activeDb != null) {
    return activeDb;
  }
  // When signed out, never open or use the legacy baqy_encrypted.sqlite as fallback data!
  throw StateError('Cannot access database while signed out. No active user database.');
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ExpenseRepositoryImpl(db);
});

// Domain UseCases Providers
final getMonthRemainingUseCaseProvider = Provider<GetMonthRemainingUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return GetMonthRemainingUseCase(repo);
});

final getCategoryTotalsUseCaseProvider = Provider<GetCategoryTotalsUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return GetCategoryTotalsUseCase(repo);
});

final getCategoryTotalsForDayUseCaseProvider =
    Provider<GetCategoryTotalsForDayUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return GetCategoryTotalsForDayUseCase(repo);
    });

final getCategoryTransactionsForDayUseCaseProvider =
    Provider<GetCategoryTransactionsForDayUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return GetCategoryTransactionsForDayUseCase(repo);
    });

final buildMonthExportDataUseCaseProvider =
    Provider<BuildMonthExportDataUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return BuildMonthExportDataUseCase(repo);
    });

final getCategoryTransactionsForMonthUseCaseProvider =
    Provider<GetCategoryTransactionsForMonthUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return GetCategoryTransactionsForMonthUseCase(repo);
    });

final hasExpensesBeforeUseCaseProvider = Provider<HasExpensesBeforeUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return HasExpensesBeforeUseCase(repo);
});

final getLatestExpenseDayForMonthUseCaseProvider =
    Provider<GetLatestExpenseDayForMonthUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return GetLatestExpenseDayForMonthUseCase(repo);
    });

final getLastTransactionsUseCaseProvider = Provider<GetLastTransactionsUseCase>(
  (ref) {
    final repo = ref.watch(expenseRepositoryProvider);
    return GetLastTransactionsUseCase(repo);
  },
);

final getLastTransactionsForMonthUseCaseProvider =
    Provider<GetLastTransactionsForMonthUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return GetLastTransactionsForMonthUseCase(repo);
    });

final getYearsWithDataUseCaseProvider = Provider<GetYearsWithDataUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return GetYearsWithDataUseCase(repo);
});

final getMonthsWithDataUseCaseProvider = Provider<GetMonthsWithDataUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return GetMonthsWithDataUseCase(repo);
});

final setMonthBudgetUseCaseProvider = Provider<SetMonthBudgetUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return SetMonthBudgetUseCase(repo);
});

final getMonthBudgetUseCaseProvider = Provider<GetMonthBudgetUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return GetMonthBudgetUseCase(repo);
});

final getDailyTransactionsUseCaseProvider =
    Provider<GetDailyTransactionsUseCase>((ref) {
      final repo = ref.watch(expenseRepositoryProvider);
      return GetDailyTransactionsUseCase(repo);
    });

final getCategoriesUseCaseProvider = Provider<GetCategoriesUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return GetCategoriesUseCase(repo);
});

final addCategoryUseCaseProvider = Provider<AddCategoryUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return AddCategoryUseCase(repo);
});

final updateCategoryUseCaseProvider = Provider<UpdateCategoryUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return UpdateCategoryUseCase(repo);
});

final addExpenseUseCaseProvider = Provider<AddExpenseUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  final gamaeyaRepo = ref.watch(gamaeyaRepositoryProvider);
  return AddExpenseUseCase(repo, gamaeyaRepo);
});

final processVoiceOperationsUseCaseProvider =
    Provider<ProcessVoiceOperationsUseCase>((ref) {
  return ProcessVoiceOperationsUseCase(
    expenseRepository: ref.watch(expenseRepositoryProvider),
    addExpenseUseCase: ref.watch(addExpenseUseCaseProvider),
    addCategoryUseCase: ref.watch(addCategoryUseCaseProvider),
    gamaeyaRepository: ref.watch(gamaeyaRepositoryProvider),
    clock: ref.watch(gamaeyaClockProvider),
  );
});

final updateTransactionUseCaseProvider = Provider<UpdateTransactionUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return UpdateTransactionUseCase(repo);
});

final deleteTransactionUseCaseProvider = Provider<DeleteTransactionUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return DeleteTransactionUseCase(repo);
});

final restoreTransactionUseCaseProvider = Provider<RestoreTransactionUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return RestoreTransactionUseCase(repo);
});

final archiveCategoryUseCaseProvider = Provider<ArchiveCategoryUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return ArchiveCategoryUseCase(repo);
});

final saveUserRuleUseCaseProvider = Provider<SaveUserRuleUseCase>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return SaveUserRuleUseCase(repo);
});

final checkMonthRolloverUseCaseProvider = Provider<CheckMonthRolloverUseCase>((
  ref,
) {
  final repo = ref.watch(expenseRepositoryProvider);
  return CheckMonthRolloverUseCase(repo);
});

final executeRolloverUseCaseProvider = Provider<ExecuteRolloverUseCase>((ref) {
  final expenseRepo = ref.watch(expenseRepositoryProvider);
  final goalRepo = ref.watch(goalRepositoryProvider);
  return ExecuteRolloverUseCase(
    expenseRepository: expenseRepo,
    goalRepository: goalRepo,
  );
});

/// Emits whenever any database table is modified (reactive trigger)
final databaseChangesProvider = StreamProvider.autoDispose<Set<TableUpdate>>((
  ref,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.tableUpdates();
});

/// List of all categories from DB (reactively updates on table changes)
final categoriesProvider = FutureProvider.autoDispose<List<CategoryItem>>((
  ref,
) async {
  ref.watch(databaseChangesProvider);
  final sw = Stopwatch()..start();
  final useCase = ref.watch(getCategoriesUseCaseProvider);
  final result = await useCase().timeout(
    const Duration(seconds: 10),
    onTimeout: () => throw TimeoutException('انتهت مهلة تحميل التصنيفات'),
  );
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] categoriesProvider: resolved ${result.length} categories in ${sw.elapsedMilliseconds}ms',
    );
  }
  return result;
});

// Presentation State Providers

/// Notifier for the currently selected month in format "YYYY-MM" (e.g. "2026-11")
class SelectedYearMonthNotifier extends Notifier<String> {
  @override
  String build() {
    final now = DateTime.now();
    final ym = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
    if (kDebugMode) {
      debugPrint(
        '[PROVIDER_DEBUG] SelectedYearMonthNotifier: initial state $ym',
      );
    }
    return ym;
  }

  void selectYearMonth(String yearMonth) {
    if (kDebugMode) {
      debugPrint(
        '[PROVIDER_DEBUG] SelectedYearMonthNotifier: switched to $yearMonth',
      );
    }
    state = yearMonth;
  }
}

final selectedYearMonthProvider =
    NotifierProvider<SelectedYearMonthNotifier, String>(
      SelectedYearMonthNotifier.new,
    );

/// Indicates whether the currently selected month is before the current calendar month (i.e. past/archived month)
final isViewingPastMonthProvider = Provider<bool>((ref) {
  final selectedYm = ref.watch(selectedYearMonthProvider);
  final now = DateTime.now();
  final currentYm = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
  return selectedYm.compareTo(currentYm) < 0;
});

/// Month remaining calculation (budget, expenses, income, remaining) for the selected month
final currentMonthRemainingProvider = FutureProvider.autoDispose<MonthRemaining>((
  ref,
) async {
  ref.watch(databaseChangesProvider);
  final yearMonth = ref.watch(selectedYearMonthProvider);
  final sw = Stopwatch()..start();
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] currentMonthRemainingProvider: starting fetch for $yearMonth',
    );
  }
  final useCase = ref.watch(getMonthRemainingUseCaseProvider);
  final result = await useCase(yearMonth).timeout(
    const Duration(seconds: 10),
    onTimeout: () => throw TimeoutException(
      'انتهت مهلة تحميل بيانات ميزانية الشهر ($yearMonth)',
    ),
  );
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] currentMonthRemainingProvider: resolved in ${sw.elapsedMilliseconds}ms: remaining=${result.remaining}, budget=${result.budget}, expenses=${result.expenses}',
    );
  }
  return result;
});

/// Fetches remaining budget and expenses for the month immediately preceding the given yearMonth
final previousMonthRemainingProvider = FutureProvider.autoDispose.family<MonthRemaining?, String>((
  ref,
  currentYm,
) async {
  ref.watch(databaseChangesProvider);
  final prevYm = ArabicDateHelper.getPreviousYearMonth(currentYm);
  final useCase = ref.watch(getMonthRemainingUseCaseProvider);
  try {
    return await useCase(prevYm);
  } catch (_) {
    return null;
  }
});

/// Fetches remaining budget, expenses, and debt cash-flow summary for a given yearMonth.
final monthRemainingForMonthProvider = FutureProvider.autoDispose.family<MonthRemaining, String>((
  ref,
  yearMonth,
) async {
  ref.watch(databaseChangesProvider);
  final useCase = ref.watch(getMonthRemainingUseCaseProvider);
  return useCase(yearMonth);
});

/// Last 3 transactions for the currently selected month
final recentTransactionsProvider = FutureProvider.autoDispose<List<TransactionItem>>((
  ref,
) async {
  ref.watch(databaseChangesProvider);
  final yearMonth = ref.watch(selectedYearMonthProvider);
  final sw = Stopwatch()..start();
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] recentTransactionsProvider: starting fetch for $yearMonth',
    );
  }
  final useCase = ref.watch(getLastTransactionsForMonthUseCaseProvider);
  final result = await useCase(yearMonth, limit: 3).timeout(
    const Duration(seconds: 10),
    onTimeout: () => throw TimeoutException('انتهت مهلة تحميل آخر المعاملات'),
  );
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] recentTransactionsProvider: resolved ${result.length} transactions in ${sw.elapsedMilliseconds}ms',
    );
  }
  return result;
});

/// Ascending list of years that have data plus the current year
final yearsWithDataProvider = FutureProvider.autoDispose<List<int>>((
  ref,
) async {
  ref.watch(databaseChangesProvider);
  final sw = Stopwatch()..start();
  final useCase = ref.watch(getYearsWithDataUseCaseProvider);
  final result = await useCase().timeout(
    const Duration(seconds: 10),
    onTimeout: () => [DateTime.now().year],
  );
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] yearsWithDataProvider: resolved years $result in ${sw.elapsedMilliseconds}ms',
    );
  }
  return result;
});

/// Set of month numbers (1..12) that have transactions or budgets in the specified year
final monthsWithDataProvider = FutureProvider.autoDispose.family<Set<int>, int>((
  ref,
  year,
) async {
  ref.watch(databaseChangesProvider);
  final sw = Stopwatch()..start();
  final useCase = ref.watch(getMonthsWithDataUseCaseProvider);
  final result = await useCase(year).timeout(
    const Duration(seconds: 10),
    onTimeout: () => {DateTime.now().month},
  );
  if (kDebugMode) {
    debugPrint(
      '[PROVIDER_DEBUG] monthsWithDataProvider: resolved months $result for year $year in ${sw.elapsedMilliseconds}ms',
    );
  }
  return result;
});

/// Category totals for a specific month (for Month Details bar chart)
final monthCategoryTotalsProvider = FutureProvider.autoDispose
    .family<List<CategoryTotal>, String>((ref, yearMonth) async {
      ref.watch(databaseChangesProvider);
      final useCase = ref.watch(getCategoryTotalsUseCaseProvider);
      return useCase(yearMonth);
    });

/// Category totals for a specific calendar day (for Month Details day list)
final dayCategoryTotalsProvider = FutureProvider.autoDispose
    .family<List<CategoryTotal>, DateTime>((ref, day) async {
      ref.watch(databaseChangesProvider);
      final normalizedDay = DateTime(day.year, day.month, day.day);
      final useCase = ref.watch(getCategoryTotalsForDayUseCaseProvider);
      return useCase(normalizedDay);
    });

/// Whether any expenses exist prior to the given day
final hasExpensesBeforeProvider = FutureProvider.autoDispose
    .family<bool, DateTime>((ref, day) async {
      ref.watch(databaseChangesProvider);
      final normalizedDay = DateTime(day.year, day.month, day.day);
      final useCase = ref.watch(hasExpensesBeforeUseCaseProvider);
      return useCase(normalizedDay);
    });

/// Transactions for a category on a specific day (for Category Details)
final categoryTransactionsForDayProvider = FutureProvider.autoDispose
    .family<List<TransactionItem>, ({int categoryId, DateTime day})>((
      ref,
      arg,
    ) async {
      ref.watch(databaseChangesProvider);
      final normalizedDay = DateTime(arg.day.year, arg.day.month, arg.day.day);
      final useCase = ref.watch(getCategoryTransactionsForDayUseCaseProvider);
      return useCase(categoryId: arg.categoryId, day: normalizedDay);
    });

/// Transactions for a category in a specific month (for Category Details)
final categoryTransactionsForMonthProvider = FutureProvider.autoDispose
    .family<List<TransactionItem>, ({int categoryId, String yearMonth})>((
      ref,
      arg,
    ) async {
      ref.watch(databaseChangesProvider);
      final useCase = ref.watch(getCategoryTransactionsForMonthUseCaseProvider);
      return useCase(categoryId: arg.categoryId, yearMonth: arg.yearMonth);
    });

/// Latest expense day for a month
final latestExpenseDayForMonthProvider = FutureProvider.autoDispose
    .family<DateTime?, String>((ref, yearMonth) async {
      ref.watch(databaseChangesProvider);
      final useCase = ref.watch(getLatestExpenseDayForMonthUseCaseProvider);
      return useCase(yearMonth);
    });

/// Total expenses for a specific category in a month in integer piastres
final categoryTotalForMonthProvider = FutureProvider.autoDispose
    .family<int, ({int categoryId, String yearMonth})>((ref, arg) async {
      ref.watch(databaseChangesProvider);
      final repo = ref.watch(expenseRepositoryProvider);
      final totals = await repo.getTotalsPerCategoryPerMonth(arg.yearMonth);
      final match = totals
          .where((c) => c.category.id == arg.categoryId)
          .firstOrNull;
      return match?.totalAmount ?? 0;
    });

/// Total expenses for a specific category on a specific day in integer piastres
final categoryTotalForDayProvider = FutureProvider.autoDispose
    .family<int, ({int categoryId, DateTime day})>((ref, arg) async {
      ref.watch(databaseChangesProvider);
      final repo = ref.watch(expenseRepositoryProvider);
      final normalizedDay = DateTime(arg.day.year, arg.day.month, arg.day.day);
      final totals = await repo.getCategoryTotalsForDay(normalizedDay);
      final match = totals
          .where((c) => c.category.id == arg.categoryId)
          .firstOrNull;
      return match?.totalAmount ?? 0;
    });

/// Tracks which months have already triggered the automatic budget sheet during this session
class HasAutoOpenedBudgetNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void markOpened(String yearMonth) {
    state = {...state, yearMonth};
  }

  void reset() {
    state = {};
  }
}

final hasAutoOpenedBudgetForMonthProvider =
    NotifierProvider<HasAutoOpenedBudgetNotifier, Set<String>>(
      HasAutoOpenedBudgetNotifier.new,
    );

// Voice Recognition & Parsing Providers

final speechRecognitionServiceProvider = Provider<SpeechRecognitionService>((
  ref,
) {
  return SpeechToTextServiceImpl();
});

class LiveVoiceTextNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setText(String text) {
    state = text;
  }

  void clear() {
    state = '';
  }
}

final liveVoiceTextProvider = NotifierProvider<LiveVoiceTextNotifier, String>(
  LiveVoiceTextNotifier.new,
);

// Audio Recording & Parsing Providers

final audioRecordingServiceProvider = Provider<AudioRecordingService>((ref) {
  final service = RecordAudioRecordingService();
  ref.onDispose(() => service.dispose());
  return service;
});

class VoiceAmplitudeNotifier extends Notifier<double> {
  @override
  double build() => 0.0;
  void setVal(double v) => state = v;
}

class VoiceRecordingDurationNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setVal(int v) => state = v;
  void increment() => state++;
}

class VoiceIsAnalyzingNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void setVal(bool v) => state = v;
}

class PendingVoiceAudioPathNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setVal(String? v) => state = v;
}

final voiceAmplitudeProvider = NotifierProvider<VoiceAmplitudeNotifier, double>(
  VoiceAmplitudeNotifier.new,
);

final voiceRecordingDurationProvider =
    NotifierProvider<VoiceRecordingDurationNotifier, int>(
      VoiceRecordingDurationNotifier.new,
    );

final voiceIsAnalyzingProvider =
    NotifierProvider<VoiceIsAnalyzingNotifier, bool>(
      VoiceIsAnalyzingNotifier.new,
    );

final pendingVoiceAudioPathProvider =
    NotifierProvider<PendingVoiceAudioPathNotifier, String?>(
      PendingVoiceAudioPathNotifier.new,
    );

final voiceDailyLimitServiceProvider = Provider<VoiceDailyLimitService>((ref) {
  return VoiceDailyLimitService(
    onSyncWidget: ({required cairoDate, required int count}) {
      return WidgetRecordingService.syncVoiceDailyLimit(
        cairoDate: cairoDate,
        count: count,
        limit: dailyVoiceLimit,
      );
    },
  );
});

final voiceRemainingTodayProvider = FutureProvider<int>((ref) async {
  String uid = 'local_default';
  try {
    uid = ref.watch(activeUserIdProvider) ?? 'local_default';
  } catch (_) {}
  final service = ref.watch(voiceDailyLimitServiceProvider);
  await service.syncToWidget(uid);
  return service.getRemainingToday(uid);
});

/// Handles local persistence of pending unsaved voice recording path
class PendingRecordingStorage {
  static Future<File> _getFile() async {
    final dir = await getTemporaryDirectory();
    return File('${dir.path}/baqy_pending_audio_path.txt');
  }

  static Future<void> save(String path) async {
    try {
      final f = await _getFile();
      f.writeAsStringSync(path);
    } catch (_) {}
  }

  static Future<String?> load() async {
    try {
      final f = await _getFile();
      if (f.existsSync()) {
        final path = f.readAsStringSync().trim();
        if (path.isNotEmpty && File(path).existsSync()) {
          return path;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> clear() async {
    try {
      final f = await _getFile();
      if (f.existsSync()) {
        f.deleteSync();
      }
    } catch (_) {}
  }
}

enum VoiceRecordingMode { expense, goal }

class VoiceRecordingNotifier extends Notifier<bool> {
  AudioRecordingService? _audioService;
  SpeechRecognitionService? _speechService;
  Timer? _durationTimer;
  Timer? _maxDurationTimer;
  StreamSubscription<double>? _amplitudeSubscription;
  BuildContext? _currentContext;
  AppLifecycleListener? _lifecycleListener;

  VoiceRecordingMode _mode = VoiceRecordingMode.expense;
  VoiceRecordingMode get mode => _mode;

  bool _isFromShortcut = false;
  bool get isFromShortcut => _isFromShortcut;

  // Multi-session text buffers & committed text across sessions
  String _committedText = '';
  String _currentPartialText = '';
  final int _sessionCount = 0;

  /// Public getters for committed text across all sessions
  String get committedText => _committedText;
  String get currentPartialText => _currentPartialText;
  int get sessionCount => _sessionCount;

  @override
  bool build() {
    _audioService = ref.watch(audioRecordingServiceProvider);
    _speechService = ref.watch(speechRecognitionServiceProvider);

    _lifecycleListener = AppLifecycleListener(
      onPause: () {
        if (state) {
          if (kDebugMode) {
            debugPrint(
              '[AUDIO_DEBUG] App went to background/paused. Stopping recording safely and preserving file.',
            );
          }
          stopRecording();
        }
      },
    );

    // Check for any pending unsaved recording upon initialization
    _checkPendingAudio();

    ref.onDispose(() {
      _lifecycleListener?.dispose();
      _durationTimer?.cancel();
      _maxDurationTimer?.cancel();
      _amplitudeSubscription?.cancel();
      _speechService?.cancel();
    });
    return false;
  }

  Future<void> _checkPendingAudio() async {
    try {
      final pending = await PendingRecordingStorage.load();
      if (pending != null) {
        ref.read(pendingVoiceAudioPathProvider.notifier).setVal(pending);
      }
    } catch (_) {}
  }

  /// Pre-initializes permissions and warms up Gemini connection
  Future<void> preInitialize({bool onlyIfPermissionGranted = false}) async {
    final service = _audioService;
    if (service == null) return;
    try {
      await service.hasPermission();
      ref.read(geminiExpenseParserProvider).warmUp();
    } catch (_) {}
  }

  String get _currentLimitUid {
    try {
      return ref.read(activeUserIdProvider) ?? 'local_default';
    } catch (_) {
      return 'local_default';
    }
  }

  Future<void> _recordDailyLimitUse() async {
    await ref.read(voiceDailyLimitServiceProvider).incrementUsedToday(_currentLimitUid);
    ref.invalidate(voiceRemainingTodayProvider);
  }

  Future<void> _showDailyLimitDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final message = l10n?.voiceDailyLimitReached ??
        'خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.';
    final addManuallyLabel = l10n?.voiceAddManuallyButton ?? 'سجّل يدوي';
    final okLabel = l10n?.voiceOkButton ?? 'موافق';

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        backgroundColor: AppColors.card,
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              okLabel,
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              GoRouter.maybeOf(context)?.push('/add-expense');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mainGreen,
              foregroundColor: Colors.white,
            ),
            child: Text(
              addManuallyLabel,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> startRecording({
    required BuildContext context,
    VoiceRecordingMode mode = VoiceRecordingMode.expense,
    bool isFromShortcut = false,
  }) async {
    if (state || ref.read(voiceIsAnalyzingProvider)) return;
    final service = _audioService;
    if (service == null) return;

    final limitService = ref.read(voiceDailyLimitServiceProvider);
    final remainingBefore = await limitService.getRemainingToday(_currentLimitUid);
    if (remainingBefore <= 0) {
      if (context.mounted) {
        await _showDailyLimitDialog(context);
      }
      return;
    }

    _mode = mode;
    _isFromShortcut = isFromShortcut;
    _currentContext = context;
    _committedText = '';
    _currentPartialText = '';

    final hasPerm = await service.hasPermission();
    if (!hasPerm) {
      if (context.mounted) {
        _showVoiceFeedbackSnackBar(
          context: context,
          message: mode == VoiceRecordingMode.goal
              ? 'يرجى تفعيل إذن الميكروفون من الإعدادات لتسجيل الأهداف'
              : 'يرجى تفعيل إذن الميكروفون من الإعدادات لتسجيل المصاريف',
        );
      }
      return;
    }

    if (context.mounted) {
      showVoiceRemainingChipOverlay(context, remainingBefore);
    }

    // Light haptic feedback on start
    HapticFeedback.lightImpact();

    // Keep screen awake
    unawaited(WakelockPlus.enable().catchError((_) {}));

    // Reset duration
    ref.read(voiceRecordingDurationProvider.notifier).setVal(0);
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state) {
        ref.read(voiceRecordingDurationProvider.notifier).increment();
      }
    });

    // Subscribe to amplitude
    _amplitudeSubscription?.cancel();
    _amplitudeSubscription = service.amplitudeStream.listen((amp) {
      ref.read(voiceAmplitudeProvider.notifier).setVal(amp);
    });

    // Only invoke fake speech service in mock/unit test environments
    if (_speechService != null && _speechService is! SpeechToTextServiceImpl) {
      try {
        await _speechService!.listen(
          onResult: (words, {bool isFinal = false}) {
            if (isFinal) {
              if (_committedText.isEmpty) {
                _committedText = words;
              } else {
                _committedText += ' $words';
              }
              _currentPartialText = '';
            } else {
              _currentPartialText = words;
            }
          },
        );
      } catch (_) {}
    }

    final path = await service.startRecording(
      onSafetyWarning: () {
        final ctx = _currentContext;
        if (ctx != null && ctx.mounted) {
          _showVoiceFeedbackSnackBar(
            context: ctx,
            message: AppLocalizations.of(ctx)?.voiceRemainingFifteenSeconds ??
                'باقي 15 ثانية',
          );
        }
      },
      onMaxDurationReached: (filePath) {
        stopRecording(context: _currentContext, hitMaxDuration: true);
      },
    );

    if (path == null) {
      _durationTimer?.cancel();
      _amplitudeSubscription?.cancel();
      unawaited(WakelockPlus.disable().catchError((_) {}));
      if (context.mounted) {
        _showVoiceFeedbackSnackBar(
          context: context,
          message: 'تعذر بدء التسجيل، يرجى المحاولة مرة أخرى',
        );
      }
      return;
    }

    // State becomes true only when really listening (readiness handling)
    state = true;
  }

  /// Cancels and discards the ongoing recording completely:
  /// stops the mic, deletes the audio file from disk, cancels timers,
  /// clears text buffers, and resets all recording state.
  Future<void> cancelRecording({BuildContext? context}) async {
    if (!state) return;
    _isFromShortcut = false;

    // Light haptic feedback on cancellation
    HapticFeedback.lightImpact();

    // Disable wakelock
    unawaited(WakelockPlus.disable().catchError((_) {}));

    _durationTimer?.cancel();
    _durationTimer = null;
    _maxDurationTimer?.cancel();
    _maxDurationTimer = null;
    _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;

    if (_speechService != null && _speechService is! SpeechToTextServiceImpl) {
      try {
        await _speechService!.stop().timeout(
          const Duration(milliseconds: 300),
          onTimeout: () {},
        );
      } catch (_) {}
    }

    ref.read(voiceAmplitudeProvider.notifier).setVal(0.0);
    ref.read(voiceRecordingDurationProvider.notifier).setVal(0);
    state = false;

    final service = _audioService;
    if (service != null) {
      try {
        final savedPath = await service.stopRecording();
        if (savedPath != null) {
          final file = File(savedPath);
          if (file.existsSync()) {
            file.deleteSync();
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[VOICE_CANCEL] Error deleting audio file: $e');
        }
      }
    }

    // Clear any pending recording pointers
    try {
      await PendingRecordingStorage.clear();
      ref.read(pendingVoiceAudioPathProvider.notifier).setVal(null);
    } catch (_) {}

    _committedText = '';
    _currentPartialText = '';

    final activeContext = context ?? _currentContext;
    if (activeContext != null && activeContext.mounted) {
      _showVoiceFeedbackSnackBar(
        context: activeContext,
        message: 'تم إلغاء التسجيل',
      );
    }
  }

  Future<void> stopRecording({
    BuildContext? context,
    bool hitMaxDuration = false,
  }) async {
    if (!state) return;
    final recordedSeconds = ref.read(voiceRecordingDurationProvider);
    VoiceTimingTracker.reset();
    VoiceTimingTracker.logRaw('REC_STOP: 0ms');
    final fromShortcut = _isFromShortcut;
    _isFromShortcut = false;
    final totalSw = Stopwatch()..start();
    final activeContext = context ?? _currentContext;
    final messenger = (activeContext != null && activeContext.mounted)
        ? ScaffoldMessenger.maybeOf(activeContext)
        : null;

    // Light haptic feedback on stop
    HapticFeedback.lightImpact();

    // Disable wakelock
    unawaited(WakelockPlus.disable().catchError((_) {}));

    _durationTimer?.cancel();
    _amplitudeSubscription?.cancel();
    if (_speechService != null && _speechService is! SpeechToTextServiceImpl) {
      try {
        await _speechService!.stop().timeout(
          const Duration(milliseconds: 300),
          onTimeout: () {},
        );
      } catch (_) {}
    }
    ref.read(voiceAmplitudeProvider.notifier).setVal(0.0);
    state = false;

    final service = _audioService;
    final isFakeTest =
        _speechService != null && _speechService is! SpeechToTextServiceImpl;
    if (service == null && !isFakeTest) return;

    String? savedPath;
    if (service != null) {
      savedPath = await service.stopRecording();
      if (savedPath != null) {
        final f = File(savedPath);
        if (f.existsSync()) {
          final sizeKb = (f.lengthSync() / 1024).toStringAsFixed(1);
          VoiceTimingTracker.logRaw('AUDIO_READY ($sizeKb KB): ${VoiceTimingTracker.elapsedMs}ms');
        }
      }
    }
    final stopToRecognizeMs = totalSw.elapsedMilliseconds;
    final capturedSpeech = '$_committedText $_currentPartialText'.trim();
    // Buffers cleared at end of session
    _committedText = '';
    _currentPartialText = '';

    if (_mode == VoiceRecordingMode.goal) {
      if (hitMaxDuration && activeContext != null && activeContext.mounted) {
        _showVoiceFeedbackSnackBar(
          context: activeContext,
          message: AppLocalizations.of(activeContext)?.voiceStoppedAtTwoMinutes ??
              'وقفنا التسجيل عند دقيقتين',
        );
      }
      await _processGoalVoice(
        savedPath: savedPath,
        fallbackSpeechText: capturedSpeech,
        context: (activeContext != null && activeContext.mounted)
            ? activeContext
            : null,
        messenger: messenger,
        totalSw: totalSw,
        stopToRecognizeMs: stopToRecognizeMs,
        audioDurationSeconds: recordedSeconds,
      );
      return;
    }

    if (savedPath == null) {
      if (activeContext != null && activeContext.mounted) {
        _showVoiceFeedbackSnackBar(
          context: activeContext,
          message: 'ما سمعتش حاجة، جرّب تاني',
        );
      }
      return;
    }

    final file = File(savedPath);
    if (!file.existsSync() || file.lengthSync() < 100) {
      if (activeContext != null && activeContext.mounted) {
        _showVoiceFeedbackSnackBar(
          context: activeContext,
          message: 'التسجيل فارغ، جرّب تاني',
        );
      }
      return;
    }

    // Persist pending audio path before processing (Data Safety: never lose recording)
    await PendingRecordingStorage.save(savedPath);
    ref.read(pendingVoiceAudioPathProvider.notifier).setVal(savedPath);

    // Immediate success feedback
    if (activeContext != null && activeContext.mounted) {
      _showVoiceFeedbackSnackBar(
        context: activeContext,
        message: hitMaxDuration
            ? (AppLocalizations.of(activeContext)?.voiceStoppedAtTwoMinutes ??
                'وقفنا التسجيل عند دقيقتين')
            : 'تم التسجيل ✓',
      );
    }

    // Process audio file with Gemini
    await processAudioFile(
      savedPath,
      fallbackSpeechText: capturedSpeech,
      context: (activeContext != null && activeContext.mounted)
          ? activeContext
          : null,
      totalSw: totalSw,
      stopToRecognizeMs: stopToRecognizeMs,
      isFromShortcut: fromShortcut,
      audioDurationSeconds: recordedSeconds,
    );
  }

  Future<void> _processGoalVoice({
    String? savedPath,
    required String fallbackSpeechText,
    BuildContext? context,
    ScaffoldMessengerState? messenger,
    Stopwatch? totalSw,
    int stopToRecognizeMs = 0,
    int? audioDurationSeconds,
  }) async {
    final activeContext = context ?? _currentContext;
    final activeMessenger =
        messenger ??
        (activeContext != null && activeContext.mounted
            ? ScaffoldMessenger.maybeOf(activeContext)
            : null);

    final limitService = ref.read(voiceDailyLimitServiceProvider);
    if (await limitService.isAtLimit(_currentLimitUid)) {
      if (activeContext != null && activeContext.mounted) {
        await _showDailyLimitDialog(activeContext);
      }
      return;
    }

    ref.read(voiceIsAnalyzingProvider.notifier).setVal(true);

    ParsedGoalResult? goalResult;
    int geminiRequestMs = 0;
    final geminiSw = Stopwatch()..start();

    final isFakeTest =
        _speechService != null && _speechService is! SpeechToTextServiceImpl;

    // 1. Try Gemini Audio Parser if file exists and has content
    if (!isFakeTest && savedPath != null) {
      final file = File(savedPath);
      if (await file.exists() && await file.length() >= 100) {
        final parser = ref.read(geminiExpenseParserProvider);
        try {
          final result = await parser.parseGoalAudio(
            file,
            audioDurationSeconds: audioDurationSeconds,
          );
          geminiRequestMs = geminiSw.elapsedMilliseconds;
          if (result != null && result.targetAmountEgp > 0) {
            goalResult = ParsedGoalResult(
              name: GoalRepositoryImpl.sanitizeName(result.goalName),
              targetAmount: result.targetAmountEgp,
              icon: GoalIconHelper.validateOrResolve(
                result.icon,
                goalName: result.goalName,
              ),
            );
          }
        } catch (_) {}
      }
    }
    if (geminiRequestMs == 0) geminiRequestMs = geminiSw.elapsedMilliseconds;

    // 2. Fallback to speech recognition text if Gemini didn't find goal
    if (goalResult == null && fallbackSpeechText.isNotEmpty) {
      goalResult = EgyptianGoalParser.parse(fallbackSpeechText);
    }

    ref.read(voiceIsAnalyzingProvider.notifier).setVal(false);

    // Clean up temporary audio file immediately (never log or save spoken sentence)
    if (savedPath != null) {
      try {
        final f = File(savedPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
      await PendingRecordingStorage.clear();
      ref.read(pendingVoiceAudioPathProvider.notifier).setVal(null);
    }

    // Validation: If no amount found, save nothing and show snackbar above button
    if (goalResult == null || goalResult.targetAmount <= 0) {
      if (activeContext != null && activeContext.mounted) {
        _showVoiceFeedbackSnackBar(
          context: activeContext,
          messenger: activeMessenger,
          message: 'ماسمعتش مبلغ، جرّب تاني',
        );
      }
      return;
    }

    // Save goal with target in piastres (never log or save spoken sentence)
    final saveSw = Stopwatch()..start();
    try {
      await ref
          .read(goalRepositoryProvider)
          .addGoal(
            name: goalResult.name,
            targetAmount: goalResult.targetAmount * 100,
            icon: goalResult.icon,
          );
      await _recordDailyLimitUse();
    } catch (_) {}
    final parseAndSaveMs = saveSw.elapsedMilliseconds;
    final totalMs =
        totalSw?.elapsedMilliseconds ??
        (stopToRecognizeMs + geminiRequestMs + parseAndSaveMs);

    if (kDebugMode) {
      debugPrint(
        '[VOICE_METRICS] stop_to_recognize: ${stopToRecognizeMs}ms, gemini_request: ${geminiRequestMs}ms, parse_and_save: ${parseAndSaveMs}ms, total: ${totalMs}ms',
      );
    }
  }

  Future<void> processAudioFile(
    String audioPath, {
    String? fallbackSpeechText,
    BuildContext? context,
    Stopwatch? totalSw,
    int stopToRecognizeMs = 0,
    bool isFromShortcut = false,
    bool showAnalyzingOverlay = true,
    int? audioDurationSeconds,
  }) async {
    if (ref.read(voiceIsAnalyzingProvider)) return;
    final activeContext = context ?? _currentContext;

    final limitService = ref.read(voiceDailyLimitServiceProvider);
    if (await limitService.isAtLimit(_currentLimitUid)) {
      if (activeContext != null && activeContext.mounted && showAnalyzingOverlay) {
        await _showDailyLimitDialog(activeContext);
      } else {
        final msg = (activeContext != null && activeContext.mounted)
            ? (AppLocalizations.of(activeContext)?.voiceDailyLimitReached ??
                'خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.')
            : 'خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.';
        if (activeContext != null && activeContext.mounted) {
          _showVoiceFeedbackSnackBar(context: activeContext, message: msg);
        }
        try {
          await NotificationService.instance.showExpenseNotSavedNotification(
            title: 'باقي',
            body: msg,
          );
        } catch (_) {}
      }
      return;
    }

    // Show analyzing state only if requested (e.g. not for background widget processing)
    if (showAnalyzingOverlay) {
      ref.read(voiceIsAnalyzingProvider.notifier).setVal(true);
    }

    final parser = ref.read(geminiExpenseParserProvider);

    final categories = await ref.read(getCategoriesUseCaseProvider)();
    final userRules = await ref
        .read(saveUserRuleUseCaseProvider)
        .getRecentRules(limit: 50);

    AudioParseResult? result;
    int geminiRequestMs = 0;
    final geminiSw = Stopwatch()..start();
    try {
      result = await parser.parseAudio(
        File(audioPath),
        categories: categories,
        userRules: userRules,
        audioDurationSeconds: audioDurationSeconds,
      );
      geminiRequestMs = geminiSw.elapsedMilliseconds;
    } catch (e) {
      geminiRequestMs = geminiSw.elapsedMilliseconds;
      if (kDebugMode) {
        debugPrint('[AUDIO_DEBUG] Exception in processAudioFile: $e');
      }
    }

    // Fallback to local parser if Gemini failed or timed out (never calls network)
    if (result == null) {
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (local parser, none): ${VoiceTimingTracker.elapsedMs}ms',
      );
      if (fallbackSpeechText != null && fallbackSpeechText.trim().isNotEmpty) {
        final localOps = EgyptianExpenseParser.parse(
          fallbackSpeechText.trim(),
          customCategories: categories.map((c) => c.name).toList(),
          userRules: userRules,
        );
        if (localOps.isNotEmpty) {
          VoiceTimingTracker.logRaw('PARSE_DONE: ${VoiceTimingTracker.elapsedMs}ms');
          result = AudioParseResult(
            transcript: fallbackSpeechText.trim(),
            operations: localOps,
          );
        }
      }
    }

    ref.read(voiceIsAnalyzingProvider.notifier).setVal(false);

    if (result == null || result.operations.isEmpty) {
      // Failed, timed out, or zero operations: show retry dialog, never open an empty sheet
      if (activeContext != null && activeContext.mounted) {
        var errorType = GeminiAudioErrorType.network;
        try {
          errorType = parser.lastAudioError;
        } catch (_) {}
        final shouldRetry = await _showVoiceRetryDialog(
          activeContext,
          errorType: errorType,
        );
        if (shouldRetry && activeContext.mounted) {
          await processAudioFile(
            audioPath,
            fallbackSpeechText: fallbackSpeechText,
            context: activeContext,
            isFromShortcut: isFromShortcut,
            showAnalyzingOverlay: showAnalyzingOverlay,
            audioDurationSeconds: audioDurationSeconds,
          );
        }
      }
      return;
    }

    // Normalize paid subscriptions into normal expenses before splitting supported vs unsupported.
    final normalizedOps = result.operations
        .map(ProcessVoiceOperationsUseCase.normalizePaidSubscription)
        .toList();

    // Separate supported vs unsupported operations per restricted voice rules.
    final unsupportedOps =
        normalizedOps.where((op) => !op.effectiveKind.isSupported).toList();
    final supportedOps =
        normalizedOps.where((op) => op.effectiveKind.isSupported).toList();

    final unsupportedMessages = <String>[];
    for (final op in unsupportedOps) {
      final msg =
          ProcessVoiceOperationsUseCase.unsupportedMessageForKind(op.effectiveKind);
      if (msg != null && !unsupportedMessages.contains(msg)) {
        unsupportedMessages.add(msg);
      }
    }

    if (supportedOps.isEmpty) {
      await _deleteAudioAfterSuccess(audioPath);
      final combinedMsg = unsupportedMessages.join('\n');
      if (combinedMsg.isNotEmpty) {
        if (activeContext != null && activeContext.mounted) {
          _showVoiceFeedbackSnackBar(
            context: activeContext,
            message: combinedMsg,
          );
        }
        if ((isFromShortcut && !showAnalyzingOverlay) ||
            activeContext == null ||
            !activeContext.mounted) {
          try {
            await NotificationService.instance.showExpenseNotSavedNotification(
              title: 'باقي',
              body: combinedMsg,
            );
          } catch (_) {}
        }
      }
      return;
    }

    if (unsupportedMessages.isNotEmpty) {
      final combinedMsg = unsupportedMessages.join('\n');
      if (activeContext != null && activeContext.mounted) {
        _showVoiceFeedbackSnackBar(
          context: activeContext,
          message: combinedMsg,
        );
      } else {
        try {
          await NotificationService.instance.showExpenseNotSavedNotification(
            title: 'باقي',
            body: combinedMsg,
          );
        } catch (_) {}
      }
    }

    // Determine whether every supported operation is completely clear and safe for auto-save.
    final bool isClear = supportedOps.every((op) =>
        op.amount != null &&
        op.amount! > 0 &&
        op.description.trim().isNotEmpty &&
        (op.effectiveKind == ParsedOperationKind.income ||
            op.effectiveKind == ParsedOperationKind.gamaeyaInstallment ||
            (op.category.trim().isNotEmpty && !op.isCategoryUnresolved)) &&
        !op.needsReview);

    final skipReview = ref.read(skipVoiceReviewProvider);

    final saveSw = Stopwatch()..start();
    if (isFromShortcut && isClear) {
      final safeCtx =
          (activeContext != null && activeContext.mounted) ? activeContext : null;
      final hasBalance = await _checkVoiceBalanceOrNotify(
        expenses: supportedOps,
        // ignore: use_build_context_synchronously
        context: safeCtx,
      );
      if (!hasBalance) {
        await _deleteAudioAfterSuccess(audioPath);
        return;
      }
      // Shortcut / widget auto-save: persist through shared use case, delete audio, show feedback
      final saveResult = await _saveVoiceOperations(
        operations: supportedOps,
        categories: categories,
        chooseGamaeya: (showAnalyzingOverlay && safeCtx != null)
            ? (active) => GamaeyaChooserBottomSheet.show(
                  context: safeCtx,
                  activeGamaeyas: active,
                )
            : null,
      );
      await _deleteAudioAfterSuccess(audioPath);

      if (saveResult.messages.isNotEmpty) {
        final msg = saveResult.messages.join('\n');
        if (safeCtx != null && safeCtx.mounted) {
          _showVoiceFeedbackSnackBar(context: safeCtx, message: msg);
        }
        if (!showAnalyzingOverlay ||
            safeCtx == null ||
            !safeCtx.mounted ||
            saveResult.hasAmbiguousGamaeyaWithoutUi) {
          try {
            await NotificationService.instance.showExpenseNotSavedNotification(
              title: 'باقي',
              body: msg,
            );
          } catch (_) {}
        }
      }

      if (saveResult.savedOperations.isNotEmpty) {
        await _recordDailyLimitUse();
        String notifBody;
        if (saveResult.savedOperations.length == 1) {
          final exp = saveResult.savedOperations.first;
          notifBody = 'تم تسجيل ${exp.amount} جنيه في ${exp.category}';
        } else {
          final total = saveResult.savedOperations
              .fold<int>(0, (sum, e) => sum + (e.amount ?? 0));
          notifBody =
              'تم تسجيل ${saveResult.savedOperations.length} عمليات بقيمة $total جنيه';
        }

        try {
          await NotificationService.instance.showExpenseRecordedNotification(
            title: 'باقي',
            body: notifBody,
          );
        } catch (_) {}

        if (activeContext != null && activeContext.mounted) {
          _showShortcutUndoSnackBar(
            context: activeContext,
            expenses: saveResult.savedOperations,
            insertedIds: saveResult.insertedTransactionIds,
          );
        }
      }
    } else if (isClear &&
        (skipReview || activeContext == null || !activeContext.mounted)) {
      final safeCtx =
          (activeContext != null && activeContext.mounted) ? activeContext : null;
      final hasBalance = await _checkVoiceBalanceOrNotify(
        expenses: supportedOps,
        // ignore: use_build_context_synchronously
        context: safeCtx,
      );
      if (!hasBalance) {
        await _deleteAudioAfterSuccess(audioPath);
        return;
      }
      final saveResult = await _saveVoiceOperations(
        operations: supportedOps,
        categories: categories,
        chooseGamaeya: (safeCtx != null && safeCtx.mounted)
            ? (active) => GamaeyaChooserBottomSheet.show(
                  context: safeCtx,
                  activeGamaeyas: active,
                )
            : null,
      );
      await _deleteAudioAfterSuccess(audioPath);
      if (saveResult.savedOperations.isNotEmpty) {
        await _recordDailyLimitUse();
      }

      if (saveResult.messages.isNotEmpty) {
        final msg = saveResult.messages.join('\n');
        if (safeCtx != null && safeCtx.mounted) {
          _showVoiceFeedbackSnackBar(context: safeCtx, message: msg);
        } else {
          try {
            await NotificationService.instance.showExpenseNotSavedNotification(
              title: 'باقي',
              body: msg,
            );
          } catch (_) {}
        }
      }
    } else if (activeContext != null && activeContext.mounted) {
      // Any operation needing review or normal microphone flow: ALWAYS show review sheet
      await VoiceExpenseReviewSheet.show(
        context: activeContext,
        initialExpenses: supportedOps,
        categories: categories,
        transcript: result.transcript,
        onSave: (reviewedExpenses) async {
          final saveResult = await _saveVoiceOperations(
            operations: reviewedExpenses,
            categories: categories,
            chooseGamaeya: (active) => activeContext.mounted
                ? GamaeyaChooserBottomSheet.show(
                    context: activeContext,
                    activeGamaeyas: active,
                  )
                : Future.value(null),
          );
          if (saveResult.insertedTransactionIds.isEmpty) {
            if (saveResult.hasCancelledChooser && saveResult.messages.isEmpty) {
              throw const VoiceReviewSaveAbortedException();
            }
            if (saveResult.messages.isNotEmpty) {
              throw VoiceReviewSaveAbortedException(
                saveResult.messages.join('\n'),
              );
            }
          }
          await _deleteAudioAfterSuccess(audioPath);
      if (saveResult.savedOperations.isNotEmpty) {
        await _recordDailyLimitUse();
      }
          if (saveResult.messages.isNotEmpty && activeContext.mounted) {
            _showVoiceFeedbackSnackBar(
              context: activeContext,
              message: saveResult.messages.join('\n'),
            );
          }
        },
      );
    }
    final parseAndSaveMs = saveSw.elapsedMilliseconds;
    final totalMs =
        totalSw?.elapsedMilliseconds ??
        (stopToRecognizeMs + geminiRequestMs + parseAndSaveMs);

    if (kDebugMode) {
      debugPrint(
        '[VOICE_METRICS] stop_to_recognize: ${stopToRecognizeMs}ms, gemini_request: ${geminiRequestMs}ms, parse_and_save: ${parseAndSaveMs}ms, total: ${totalMs}ms',
      );
    }
  }

  Future<void> _deleteAudioAfterSuccess(String audioPath) async {
    try {
      final f = File(audioPath);
      if (f.existsSync()) {
        f.deleteSync();
      }
    } catch (_) {}
    await PendingRecordingStorage.clear();
    ref.read(pendingVoiceAudioPathProvider.notifier).setVal(null);
  }

  Future<void> discardPendingAudio() async {
    final current = ref.read(pendingVoiceAudioPathProvider);
    if (current != null) {
      try {
        final f = File(current);
        if (f.existsSync()) {
          f.deleteSync();
        }
      } catch (_) {}
    }
    await PendingRecordingStorage.clear();
    ref.read(pendingVoiceAudioPathProvider.notifier).setVal(null);
  }

  Future<bool> _showVoiceRetryDialog(
    BuildContext context, {
    GeminiAudioErrorType errorType = GeminiAudioErrorType.network,
  }) async {
    final l10n = AppLocalizations.of(context);
    final isBusy = errorType == GeminiAudioErrorType.rateLimited ||
        errorType == GeminiAudioErrorType.serverError ||
        errorType == GeminiAudioErrorType.timeout ||
        errorType == GeminiAudioErrorType.badRequest;
    final message = isBusy
        ? (l10n?.voiceServiceBusyError ??
            'الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.')
        : (l10n?.voiceConnectionError ?? 'تعذر الاتصال، حاول تاني');
    final retryLabel = l10n?.retry ?? 'إعادة المحاولة';
    final cancelLabel = l10n?.cancel ?? 'إلغاء';

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        backgroundColor: AppColors.card,
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              cancelLabel,
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mainGreen,
              foregroundColor: Colors.white,
            ),
            child: Text(
              retryLabel,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // Backward compatibility static helpers
  static String mergeVoiceSessions(List<String> sessions) {
    String result = '';
    for (final s in sessions) {
      result = mergeCommittedWithNew(result, s);
    }
    return result;
  }

  static String mergeCommittedWithNew(String committed, String newText) {
    final cTrim = committed.trim();
    final nTrim = newText.trim();

    if (cTrim.isEmpty) return nTrim;
    if (nTrim.isEmpty) return cTrim;
    if (cTrim == nTrim) return cTrim;
    if (cTrim.endsWith(nTrim)) return cTrim;
    if (nTrim.startsWith(cTrim)) return nTrim;

    final cWords = cTrim.split(RegExp(r'\s+'));
    final nWords = nTrim.split(RegExp(r'\s+'));
    final maxOverlap = cWords.length < nWords.length
        ? cWords.length
        : nWords.length;

    int overlapCount = 0;
    for (int k = maxOverlap; k >= 1; k--) {
      final cSuffix = cWords.sublist(cWords.length - k).join(' ');
      final nPrefix = nWords.sublist(0, k).join(' ');
      if (cSuffix == nPrefix) {
        overlapCount = k;
        break;
      }
    }

    if (overlapCount > 0) {
      final remaining = nWords.sublist(overlapCount).join(' ');
      if (remaining.isEmpty) {
        return cTrim;
      }
      return '$cTrim $remaining';
    }

    return '$cTrim $nTrim';
  }

  Future<bool> _checkVoiceBalanceOrNotify({
    required List<ParsedExpense> expenses,
    BuildContext? context,
  }) async {
    final totalRequestedPiastres = expenses.fold<int>(
      0,
      (sum, exp) {
        final kind = exp.effectiveKind;
        if (kind != ParsedOperationKind.expense &&
            kind != ParsedOperationKind.gamaeyaInstallment) {
          return sum;
        }
        return sum +
            ((exp.amount != null && exp.amount! > 0)
                ? exp.amountInPiastres
                : 0);
      },
    );
    if (totalRequestedPiastres <= 0) return true;

    final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
    final currentYm = ArabicDateHelper.formatYearMonthKey(
      nowCairo.year,
      nowCairo.month,
    );
    final monthRemaining =
        await ref.read(getMonthRemainingUseCaseProvider)(currentYm);
    if (totalRequestedPiastres <= monthRemaining.remaining) {
      return true;
    }

    if (context != null && context.mounted) {
      await InsufficientBalanceDialog.show(
        context: context,
        requestedPiastres: totalRequestedPiastres,
        availablePiastres: monthRemaining.remaining,
      );
    } else {
      try {
        await NotificationService.instance.showExpenseNotSavedNotification(
          title: 'باقي',
          body: 'لم يتم حفظ المصروف، افتح التطبيق للمراجعة',
        );
      } catch (_) {}
    }
    return false;
  }

  Future<VoiceOperationsResult> _saveVoiceOperations({
    required List<ParsedExpense> operations,
    required List<CategoryItem> categories,
    Future<GamaeyaItem?> Function(List<GamaeyaItem> activeGamaeyas)?
        chooseGamaeya,
  }) async {
    final processor = ref.read(processVoiceOperationsUseCaseProvider);
    final now = DateTime.now().toUtc();

    // Clear committed accumulator after save
    _committedText = '';
    _currentPartialText = '';

    final result = await processor(
      operations: operations,
      categories: categories,
      chooseGamaeya: chooseGamaeya,
    );

    if (result.insertedTransactionIds.isNotEmpty) {
      // Refresh Home data
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(currentMonthRemainingProvider);
      ref.invalidate(yearsWithDataProvider);
      ref.invalidate(monthsWithDataProvider(now.year));
      final currentYm = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
      ref.invalidate(monthCategoryTotalsProvider(currentYm));
      ref.invalidate(categoriesProvider);
      if (result.hasGamaeyaInstallmentSaved) {
        ref.invalidate(gamaeyasStreamProvider);
      }
    }

    VoiceTimingTracker.logRaw('SAVE_DONE: ${VoiceTimingTracker.elapsedMs}ms');
    VoiceTimingTracker.logRaw(
        'TOTAL (REC_STOP -> SAVE_DONE): ${VoiceTimingTracker.elapsedMs}ms');

    return result;
  }

  void _showShortcutUndoSnackBar({
    required BuildContext context,
    required List<ParsedExpense> expenses,
    required List<int> insertedIds,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final l10n = AppLocalizations.of(context);
    String message;
    if (expenses.length == 1) {
      final exp = expenses.first;
      final amount = exp.amount?.toString() ?? '0';
      final category = exp.category;
      message = l10n?.shortcutExpenseRecordedSingle(amount, category) ??
          'تم تسجيل $amount جنيه في $category';
    } else {
      final total = expenses.fold<int>(0, (sum, e) => sum + (e.amount ?? 0));
      final count = expenses.length;
      final amount = total.toString();
      message = l10n?.shortcutExpenseRecordedMultiple(count, amount) ??
          'تم تسجيل $count مصاريف بقيمة $amount جنيه';
    }

    final undoLabel = l10n?.undo ?? 'تراجع';

    ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? controller;
    messenger.clearSnackBars();
    controller = messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        dismissDirection: DismissDirection.horizontal,
        margin: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 84.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        content: _AutoDismissSnackBarContent(
          message: message,
          duration: const Duration(seconds: 5),
          onTimeout: () {
            // Force close after 5s even when Android accessibleNavigation keeps action SnackBars open.
            if (messenger.mounted) {
              controller?.close();
            }
          },
        ),
        action: SnackBarAction(
          label: undoLabel,
          textColor: Colors.amberAccent,
          onPressed: () async {
            final deleteTx = ref.read(deleteTransactionUseCaseProvider);
            for (final id in insertedIds) {
              try {
                await deleteTx(id);
              } catch (_) {}
            }
            final now = DateTime.now().toUtc();
            ref.invalidate(recentTransactionsProvider);
            ref.invalidate(currentMonthRemainingProvider);
            ref.invalidate(yearsWithDataProvider);
            ref.invalidate(monthsWithDataProvider(now.year));
            final currentYm = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
            ref.invalidate(monthCategoryTotalsProvider(currentYm));
            ref.invalidate(categoriesProvider);
          },
        ),
      ),
    );
  }

  void _showVoiceFeedbackSnackBar({
    BuildContext? context,
    ScaffoldMessengerState? messenger,
    required String message,
  }) {
    final target =
        messenger ??
        (context != null && context.mounted
            ? ScaffoldMessenger.maybeOf(context)
            : null);
    if (target == null) return;
    target.hideCurrentSnackBar();
    target.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 84.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14.0, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

final geminiExpenseParserProvider = Provider<GeminiExpenseParser>((ref) {
  return GeminiExpenseParser();
});

final skipVoiceReviewProvider = Provider<bool>((ref) => false);

class _AutoDismissSnackBarContent extends StatefulWidget {
  const _AutoDismissSnackBarContent({
    required this.message,
    required this.duration,
    required this.onTimeout,
  });

  final String message;
  final Duration duration;
  final VoidCallback onTimeout;

  @override
  State<_AutoDismissSnackBarContent> createState() =>
      _AutoDismissSnackBarContentState();
}

class _AutoDismissSnackBarContentState
    extends State<_AutoDismissSnackBarContent> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onTimeout);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      widget.message,
      style: const TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontWeight: FontWeight.w600,
        fontSize: 14.0,
      ),
    );
  }
}

final voiceRecordingProvider = NotifierProvider<VoiceRecordingNotifier, bool>(
  VoiceRecordingNotifier.new,
);
