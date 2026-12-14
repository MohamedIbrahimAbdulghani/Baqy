import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/core/utils/cairo_time_helper.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/audio_recording_service.dart';
import 'package:baqy/features/expenses/data/services/gemini_expense_parser.dart';
import 'package:baqy/features/expenses/domain/models/parsed_expense.dart';
import 'package:baqy/features/expenses/domain/usecases/add_category_usecase.dart';
import 'package:baqy/features/expenses/domain/usecases/add_expense_usecase.dart';
import 'package:baqy/features/expenses/domain/usecases/process_voice_operations_usecase.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/gamaeya/data/repositories/gamaeya_repository_impl.dart';
import 'package:baqy/features/gamaeya/presentation/providers/gamaeya_providers.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  final List<String> notSavedBodies = [];
  final List<String> recordedBodies = [];

  @override
  Future<void> showExpenseNotSavedNotification({
    required String title,
    required String body,
  }) async {
    notSavedBodies.add(body);
  }

  @override
  Future<void> showExpenseRecordedNotification({
    required String title,
    required String body,
  }) async {
    recordedBodies.add(body);
  }

  @override
  Future<void> rescheduleGamaeyas(List gamaeyas) async {}

  @override
  Future<void> cancelGamaeyaNotification(int gamaeyaId) async {}
}

class _FakeAudioRecordingService implements AudioRecordingService {
  @override
  Stream<double> get amplitudeStream => const Stream.empty();

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<String?> startRecording({
    VoidCallback? onSafetyWarning,
    void Function(String filePath)? onMaxDurationReached,
  }) async =>
      null;

  @override
  Future<String?> stopRecording() async => null;

  @override
  Future<void> cancelRecording() async {}

  @override
  bool get isRecording => false;

  @override
  Future<void> dispose() async {}
}

class _FakeAudioTransport implements GeminiAudioTransport {
  _FakeAudioTransport(this._handler);

  final Future<String> Function({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Schema responseSchema,
    required Duration timeout,
    required bool includeThinking,
  }) _handler;

  @override
  Future<String> sendAudio({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Schema responseSchema,
    required Duration timeout,
    bool includeThinking = true,
  }) {
    return _handler(
      model: model,
      systemPrompt: systemPrompt,
      audioBytes: audioBytes,
      userText: userText,
      responseSchema: responseSchema,
      timeout: timeout,
      includeThinking: includeThinking,
    );
  }
}

Future<File> _createDummyAudioFile() async {
  final dir = await Directory.systemTemp.createTemp('baqy_voice_test_');
  final file = File('${dir.path}/sample.m4a');
  await file.writeAsBytes(List<int>.filled(256, 7));
  return file;
}

void main() {
  late AppDatabase db;
  late ExpenseRepositoryImpl expenseRepo;
  late GamaeyaRepositoryImpl gamaeyaRepo;
  late ProcessVoiceOperationsUseCase useCase;
  late _FakeNotificationService fakeNotif;

  final fixedNow = DateTime.utc(2026, 6, 15, 10, 0);

  setUp(() async {
    fakeNotif = _FakeNotificationService();
    NotificationService.testInstance = fakeNotif;

    db = AppDatabase(NativeDatabase.memory());
    expenseRepo = ExpenseRepositoryImpl(db);
    gamaeyaRepo = GamaeyaRepositoryImpl(db, clock: () => fixedNow);
    useCase = ProcessVoiceOperationsUseCase(
      expenseRepository: expenseRepo,
      addExpenseUseCase: AddExpenseUseCase(expenseRepo, gamaeyaRepo),
      addCategoryUseCase: AddCategoryUseCase(expenseRepo),
      gamaeyaRepository: gamaeyaRepo,
      clock: () => fixedNow,
    );
    await expenseRepo.setMonthBudget(yearMonth: '2026-06', amount: 1000000);
    final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
    final currentYm =
        ArabicDateHelper.formatYearMonthKey(nowCairo.year, nowCairo.month);
    await expenseRepo.setMonthBudget(yearMonth: currentYm, amount: 1000000);
  });

  tearDown(() async {
    await db.close();
  });

  group('Schema & Parsing', () {
    test('All three response schemas (REST + AI Logic) contain kind enum and gamaeyaName', () {
      const expectedKinds = [
        'expense',
        'income',
        'gamaeya_installment',
        'debt',
        'goal',
        'subscription',
        'expected_income',
        'other',
      ];

      final audioItemProps = (GeminiExpenseParser.audioResponseSchema['properties']
              ['operations']['items']['properties'] as Map<String, dynamic>);
      final textItemProps = (GeminiExpenseParser.responseSchema['items']
          ['properties'] as Map<String, dynamic>);

      for (final props in [audioItemProps, textItemProps]) {
        expect(props.containsKey('kind'), isTrue);
        expect(props['kind']['type'], 'STRING');
        expect(props['kind']['enum'], expectedKinds);
        expect(props.containsKey('gamaeyaName'), isTrue);
        expect(props['gamaeyaName']['type'], 'STRING');
      }

      final aiLogicJson = GeminiExpenseParser.audioAiLogicSchema.toJson();
      final aiLogicRootProps =
          aiLogicJson['properties'] as Map<String, dynamic>;
      final aiLogicOps = aiLogicRootProps['operations'] as Map<String, dynamic>;
      final aiLogicItems = aiLogicOps['items'] as Map<String, dynamic>;
      final aiLogicProps = aiLogicItems['properties'] as Map<String, dynamic>;
      final aiLogicKind = aiLogicProps['kind'] as Map<String, dynamic>;
      expect(aiLogicProps.containsKey('kind'), isTrue);
      expect(aiLogicKind['enum'], expectedKinds);
      expect(aiLogicProps.containsKey('gamaeyaName'), isTrue);
    });

    test('Missing or invalid kind falls back to expense as today', () {
      final missingKind = ParsedExpense.fromJson({
        'amount_egp': 50,
        'description': 'قهوة',
        'category_name': 'مشروبات وكافيهات',
      });
      expect(missingKind.kind, ParsedOperationKind.expense);
      expect(missingKind.effectiveKind, ParsedOperationKind.expense);

      final invalidKind = ParsedExpense.fromJson({
        'amount_egp': 80,
        'description': 'غدا',
        'category_name': 'أكل',
        'kind': 'unknown_future_kind',
      });
      expect(invalidKind.kind, ParsedOperationKind.expense);
      expect(invalidKind.effectiveKind, ParsedOperationKind.expense);
    });
  });

  group('Restricted Voice Handling (Domain UseCase)', () {
    test('Each unsupported kind saves nothing and returns exact Arabic message',
        () async {
      final categories = await expenseRepo.getCategories();
      final cases = <({ParsedOperationKind kind, String expectedMessage})>[
        (
          kind: ParsedOperationKind.debt,
          expectedMessage:
              'الديون بتتسجّل من شاشة الديون علشان تحدد الشخص وميعاد السداد.',
        ),
        (
          kind: ParsedOperationKind.goal,
          expectedMessage: 'الأهداف بتتسجّل من شاشة الأهداف.',
        ),
        (
          kind: ParsedOperationKind.subscription,
          expectedMessage: 'الاشتراكات والمواعيد بتتسجّل من تاب المواعيد.',
        ),
        (
          kind: ParsedOperationKind.expectedIncome,
          expectedMessage:
              'الدخل المتوقع بيتسجّل من تاب المواعيد ← دخل متوقع.',
        ),
        (
          kind: ParsedOperationKind.other,
          expectedMessage: 'مقدرتش أسجّل ده بالصوت. سجّله يدوي.',
        ),
      ];

      for (final c in cases) {
        final res = await useCase(
          operations: [
            ParsedExpense(
              amount: 500,
              description: 'عملية غير مدعومة',
              category: 'أخرى',
              kind: c.kind,
            ),
          ],
          categories: categories,
        );

        expect(res.insertedTransactionIds, isEmpty);
        expect(res.savedOperations, isEmpty);
        expect(res.messages, [c.expectedMessage]);
      }

      final txs = await db.select(db.transactions).get();
      expect(txs, isEmpty);
    });

    test('Paid subscription with payment phrase (e.g. دفعت اشتراك جوجل) saves as expense in اشتراكات', () async {
      final categories = await expenseRepo.getCategories();
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 200,
            description: 'اشتراك جوجل',
            category: 'أخرى',
            sourceText: 'دفعت اشتراك جوجل ب 200 جنيه',
            kind: ParsedOperationKind.subscription,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds.length, 1);
      expect(res.messages, isEmpty);

      final txs = await db.select(db.transactions).get();
      expect(txs.length, 1);
      expect(txs.first.kind, 'expense');
      expect(txs.first.amount, 20000);
      final subCat = categories.firstWhere((c) => c.name == 'اشتراكات');
      expect(txs.first.categoryId, subCat.id);
    });

    test('Subscription reminder phrase (e.g. فكّرني بميعاد اشتراك) stays blocked', () async {
      final categories = await expenseRepo.getCategories();
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 200,
            description: 'اشتراك جوجل',
            category: 'اشتراكات',
            sourceText: 'فكّرني بميعاد اشتراك جوجل ب 200 جنيه',
            kind: ParsedOperationKind.subscription,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds, isEmpty);
      expect(res.messages, ['الاشتراكات والمواعيد بتتسجّل من تاب المواعيد.']);
      final txs = await db.select(db.transactions).get();
      expect(txs, isEmpty);
    });

    test('Normal expense and normal income save as before', () async {
      final categories = await expenseRepo.getCategories();
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 120,
            description: 'غدا',
            category: 'أكل',
            kind: ParsedOperationKind.expense,
          ),
          ParsedExpense(
            amount: 3000,
            description: 'مكافأة شغل',
            category: 'أخرى',
            kind: ParsedOperationKind.income,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds.length, 2);
      expect(res.messages, isEmpty);

      final txs = await db.select(db.transactions).get();
      expect(txs.length, 2);
      final expTx = txs.firstWhere((t) => t.kind == 'expense');
      final incTx = txs.firstWhere((t) => t.kind == 'income');
      expect(expTx.amount, 12000);
      expect(expTx.description, 'غدا');
      expect(expTx.source, 'voice');
      expect(incTx.amount, 300000);
      expect(incTx.description, 'مكافأة شغل');
      expect(incTx.source, 'voice');
    });

    test('No active gamaeya saves nothing and returns exact Arabic message',
        () async {
      final categories = await expenseRepo.getCategories();
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 1000,
            description: 'قسط جمعية',
            category: 'جمعيات',
            kind: ParsedOperationKind.gamaeyaInstallment,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds, isEmpty);
      expect(
        res.messages,
        ['مفيش جمعية متسجّلة. اعمل جمعية من شاشة الجمعيات الأول.'],
      );
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.gamaeyaPayments).get(), isEmpty);
    });

    test('One active gamaeya links automatically', () async {
      final gamaeyaId = await gamaeyaRepo.addGamaeya(
        name: 'جمعية الشغل',
        monthlyAmount: 1000,
        totalMonths: 5,
        payoutTurn: 2,
        startDate: DateTime(2026, 6, 1),
        payoutAmount: 5000,
      );
      final categories = await expenseRepo.getCategories();

      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 1000,
            description: 'قسط الجمعية',
            category: 'جمعيات',
            kind: ParsedOperationKind.gamaeyaInstallment,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds.length, 1);
      expect(res.messages, isEmpty);

      final payments = await gamaeyaRepo.getPaymentsForGamaeya(gamaeyaId);
      expect(payments.length, 1);
      expect(payments.first.monthNumber, 1);
    });

    test('Several active gamaeyas with unique normalized name match link correctly',
        () async {
      final g1 = await gamaeyaRepo.addGamaeya(
        name: 'جمعية العيلة',
        monthlyAmount: 500,
        totalMonths: 4,
        payoutTurn: 1,
        startDate: DateTime(2026, 6, 1),
        payoutAmount: 2000,
      );
      final g2 = await gamaeyaRepo.addGamaeya(
        name: 'أصدقاء العمل',
        monthlyAmount: 1000,
        totalMonths: 6,
        payoutTurn: 3,
        startDate: DateTime(2026, 6, 1),
        payoutAmount: 6000,
      );
      final categories = await expenseRepo.getCategories();

      // Normalized match: 'اصدقاء العمل' (no hamza) matches 'أصدقاء العمل'
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 1000,
            description: 'قسط جمعية',
            category: 'جمعيات',
            kind: ParsedOperationKind.gamaeyaInstallment,
            gamaeyaName: '  اصدقاء   العمل ',
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds.length, 1);
      expect(res.messages, isEmpty);
      expect(await gamaeyaRepo.getPaymentsForGamaeya(g1), isEmpty);
      expect((await gamaeyaRepo.getPaymentsForGamaeya(g2)).length, 1);
    });

    test('Several active gamaeyas without match: cancelled chooser saves nothing',
        () async {
      await gamaeyaRepo.addGamaeya(
        name: 'جمعية العيلة',
        monthlyAmount: 500,
        totalMonths: 4,
        payoutTurn: 1,
        startDate: DateTime(2026, 6, 1),
        payoutAmount: 2000,
      );
      await gamaeyaRepo.addGamaeya(
        name: 'جمعية الشغل',
        monthlyAmount: 1000,
        totalMonths: 6,
        payoutTurn: 3,
        startDate: DateTime(2026, 6, 1),
        payoutAmount: 6000,
      );
      final categories = await expenseRepo.getCategories();

      bool chooserCalled = false;
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 1000,
            description: 'قسط جمعية',
            category: 'جمعيات',
            kind: ParsedOperationKind.gamaeyaInstallment,
          ),
        ],
        categories: categories,
        chooseGamaeya: (active) async {
          chooserCalled = true;
          expect(active.length, 2);
          return null; // User cancelled
        },
      );

      expect(chooserCalled, isTrue);
      expect(res.hasCancelledChooser, isTrue);
      expect(res.insertedTransactionIds, isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.gamaeyaPayments).get(), isEmpty);
    });

    test(
        'Unlinked gamaeya-category expense (kind=expense, category=جمعيات) is never saved unlinked',
        () async {
      final categories = await expenseRepo.getCategories();
      // No active gamaeya exists; must NOT save an unlinked expense!
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 500,
            description: 'جمعية',
            category: 'جمعيات',
            kind: ParsedOperationKind.expense,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds, isEmpty);
      expect(
        res.messages,
        ['مفيش جمعية متسجّلة. اعمل جمعية من شاشة الجمعيات الأول.'],
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('Manual gamaeya refusal (amount mismatch) saves nothing and returns refusal message',
        () async {
      await gamaeyaRepo.addGamaeya(
        name: 'جمعية الشغل',
        monthlyAmount: 1000,
        totalMonths: 5,
        payoutTurn: 2,
        startDate: DateTime(2026, 6, 1),
        payoutAmount: 5000,
      );
      final categories = await expenseRepo.getCategories();

      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 500, // Mismatch: expected 1000
            description: 'قسط الجمعية',
            category: 'جمعيات',
            kind: ParsedOperationKind.gamaeyaInstallment,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds, isEmpty);
      expect(res.messages.length, 1);
      expect(res.messages.first, contains('1000'));
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.gamaeyaPayments).get(), isEmpty);
    });

    test(
        'Multi-item recording saves supported items and skips unsupported items with messages',
        () async {
      final categories = await expenseRepo.getCategories();
      final res = await useCase(
        operations: const [
          ParsedExpense(
            amount: 60,
            description: 'فطار',
            category: 'أكل',
            kind: ParsedOperationKind.expense,
          ),
          ParsedExpense(
            amount: 400,
            description: 'سلف لأحمد',
            category: 'ديون وأقساط',
            kind: ParsedOperationKind.debt,
          ),
          ParsedExpense(
            amount: 2000,
            description: 'بونص',
            category: 'أخرى',
            kind: ParsedOperationKind.income,
          ),
        ],
        categories: categories,
      );

      expect(res.insertedTransactionIds.length, 2);
      expect(res.savedOperations.length, 2);
      expect(
        res.messages,
        ['الديون بتتسجّل من شاشة الديون علشان تحدد الشخص وميعاد السداد.'],
      );
      final txs = await db.select(db.transactions).get();
      expect(txs.length, 2);
    });
  });

  group('UI & Widget Entry-Point Flows', () {
    testWidgets(
        'In-app chooser bottom sheet lists active gamaeyas and saves only when picked',
        (tester) async {
      final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
      final currentStart = DateTime(nowCairo.year, nowCairo.month, 1);
      late int g1;
      late int g2;
      late File audioFile;

      await tester.runAsync(() async {
        g1 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية العيلة',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: currentStart,
          payoutAmount: 2000,
        );
        g2 = await gamaeyaRepo.addGamaeya(
          name: 'جمعية الشغل',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 2,
          startDate: currentStart,
          payoutAmount: 5000,
        );
        audioFile = await _createDummyAudioFile();
      });

      final fakeTransport = _FakeAudioTransport(({
        required String model,
        required String systemPrompt,
        required Uint8List audioBytes,
        required String userText,
        required Schema responseSchema,
        required Duration timeout,
        required bool includeThinking,
      }) async {
        return jsonEncode({
          'transcript': 'دفعت قسط الجمعية 1000 جنيه',
          'operations': [
            {
              'amount_egp': 1000,
              'description': 'قسط الجمعية',
              'category_name': 'جمعيات',
              'is_new_category': false,
              'source_text': 'دفعت قسط الجمعية 1000 جنيه',
              'confidence': 0.99,
              'needs_review': false,
              'kind': 'gamaeya_installment',
              'gamaeyaName': '',
            },
          ],
        });
      });

      late BuildContext capturedContext;

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          gamaeyaClockProvider.overrideWithValue(() => DateTime.now()),
          gamaeyaRepositoryProvider.overrideWithValue(gamaeyaRepo),
          audioRecordingServiceProvider
              .overrideWithValue(_FakeAudioRecordingService()),
          geminiExpenseParserProvider.overrideWithValue(
            GeminiExpenseParser(audioTransport: fakeTransport),
          ),
          skipVoiceReviewProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ar')],
            home: Scaffold(
              body: Builder(
                builder: (ctx) {
                  capturedContext = ctx;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      late Future<void> processFuture;
      await tester.runAsync(() async {
        processFuture = container
            .read(voiceRecordingProvider.notifier)
            .processAudioFile(audioFile.path, context: capturedContext);
      });

      for (int i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.text('القسط ده لأنهي جمعية؟').evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();

      // Chooser sheet must be visible with exact title and nothing saved yet!
      expect(find.text('القسط ده لأنهي جمعية؟'), findsOneWidget);
      expect(find.text('جمعية العيلة'), findsOneWidget);
      expect(find.text('جمعية الشغل'), findsOneWidget);
      final paymentsBefore =
          await tester.runAsync(() => db.select(db.gamaeyaPayments).get());
      expect(paymentsBefore, isEmpty);

      // Tap "جمعية الشغل"
      await tester.tap(find.text('جمعية الشغل'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => processFuture);

      final g1Payments =
          await tester.runAsync(() => gamaeyaRepo.getPaymentsForGamaeya(g1));
      final g2Payments =
          await tester.runAsync(() => gamaeyaRepo.getPaymentsForGamaeya(g2));
      expect(g1Payments, isEmpty);
      expect(g2Payments?.length, 1);
    });

    testWidgets(
        'Widget flow (no chooser UI) with ambiguous gamaeya saves nothing and notifies user',
        (tester) async {
      final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
      final currentStart = DateTime(nowCairo.year, nowCairo.month, 1);
      late File audioFile;

      await tester.runAsync(() async {
        await gamaeyaRepo.addGamaeya(
          name: 'جمعية العيلة',
          monthlyAmount: 500,
          totalMonths: 4,
          payoutTurn: 1,
          startDate: currentStart,
          payoutAmount: 2000,
        );
        await gamaeyaRepo.addGamaeya(
          name: 'جمعية الشغل',
          monthlyAmount: 1000,
          totalMonths: 5,
          payoutTurn: 2,
          startDate: currentStart,
          payoutAmount: 5000,
        );
        audioFile = await _createDummyAudioFile();
      });

      final fakeTransport = _FakeAudioTransport(({
        required String model,
        required String systemPrompt,
        required Uint8List audioBytes,
        required String userText,
        required Schema responseSchema,
        required Duration timeout,
        required bool includeThinking,
      }) async {
        return jsonEncode({
          'transcript': 'دفعت قسط الجمعية 1000 جنيه',
          'operations': [
            {
              'amount_egp': 1000,
              'description': 'قسط الجمعية',
              'category_name': 'جمعيات',
              'is_new_category': false,
              'source_text': 'دفعت قسط الجمعية 1000 جنيه',
              'confidence': 0.99,
              'needs_review': false,
              'kind': 'gamaeya_installment',
              'gamaeyaName': '',
            },
          ],
        });
      });

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          gamaeyaClockProvider.overrideWithValue(() => DateTime.now()),
          gamaeyaRepositoryProvider.overrideWithValue(gamaeyaRepo),
          audioRecordingServiceProvider
              .overrideWithValue(_FakeAudioRecordingService()),
          geminiExpenseParserProvider.overrideWithValue(
            GeminiExpenseParser(audioTransport: fakeTransport),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.runAsync(() async {
        await container.read(voiceRecordingProvider.notifier).processAudioFile(
              audioFile.path,
              context: null,
              isFromShortcut: true,
              showAnalyzingOverlay: false,
            );
      });

      final txs = await tester.runAsync(() => db.select(db.transactions).get());
      final payments =
          await tester.runAsync(() => db.select(db.gamaeyaPayments).get());
      expect(txs, isEmpty);
      expect(payments, isEmpty);
      expect(
        fakeNotif.notSavedBodies,
        contains(ProcessVoiceOperationsUseCase.ambiguousGamaeyaWidgetMessage),
      );
    });
  });
}
