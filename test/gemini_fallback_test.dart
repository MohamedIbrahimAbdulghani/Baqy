import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/core/utils/cairo_time_helper.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/audio_recording_service.dart';
import 'package:baqy/features/expenses/data/services/gemini_expense_parser.dart';
import 'package:baqy/features/expenses/domain/models/category_item.dart';
import 'package:baqy/features/expenses/domain/models/parsed_expense.dart';
import 'package:baqy/features/expenses/domain/parser/egyptian_expense_parser.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/expenses/presentation/widgets/voice_expense_review_sheet.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeAudioRecordingService implements AudioRecordingService {
  @override
  Stream<double> get amplitudeStream => const Stream<double>.empty();

  @override
  Future<void> cancelRecording() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> hasPermission() async => true;

  @override
  bool get isRecording => false;

  @override
  Future<String?> startRecording({
    void Function()? onSafetyWarning,
    void Function(String path)? onMaxDurationReached,
  }) async => null;

  @override
  Future<String?> stopRecording() async => null;
}

class _FakeVoiceNotificationService extends NotificationService {
  _FakeVoiceNotificationService() : super.test();

  final List<({String title, String body})> notSavedCalls = [];

  @override
  Future<void> showExpenseNotSavedNotification({
    required String title,
    required String body,
  }) async {
    notSavedCalls.add((title: title, body: body));
  }
}

class _FakeGeminiAudioTransport implements GeminiAudioTransport {
  _FakeGeminiAudioTransport(this._handler);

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

void main() {
  group('Gemini Fast Fallback, Offline & Latency Tests', () {
    late Directory tempDir;
    late File audioFile;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync();
      audioFile = File('${tempDir.path}/test_voice.m4a');
      audioFile.writeAsBytesSync(List.filled(200, 1));
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      '1. Model chain has at most ONE primary and ONE backup (fallback order: primary -> backup)',
      () async {
        final requestedModels = <String>[];

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          requestedModels.add(model);

          if (model.contains('gemini-3.5-flash-lite')) {
            throw QuotaExceeded('Rate limited');
          } else if (model.contains('gemini-3.6-flash')) {
            return jsonEncode({
              'transcript': 'فطار ب 50 جنيه',
              'operations': [
                {
                  'amount_egp': 50,
                  'description': 'فطار',
                  'category_name': 'أكل',
                  'is_new_category': false,
                  'source_text': 'فطار ب 50 جنيه',
                  'confidence': 0.99,
                  'needs_review': false,
                },
              ],
            });
          }
          throw ServerException('Not found');
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        expect(GeminiExpenseParser.modelName, 'gemini-3.5-flash-lite');
        expect(GeminiExpenseParser.backupModelName, 'gemini-3.6-flash');

        final result = await parser.parseAudio(audioFile);

        expect(result, isNotNull);
        expect(result!.transcript, 'فطار ب 50 جنيه');
        expect(result.operations.length, 1);
        expect(result.operations.first.amount, 50);

        expect(requestedModels.length, 2);
        expect(requestedModels[0], 'gemini-3.5-flash-lite');
        expect(requestedModels[1], 'gemini-3.6-flash');
      },
    );

    test(
      '2. Audio request passes audioAiLogicSchema and includeThinking true for primary and backup',
      () async {
        final attempts = <({String model, Schema schema, bool includeThinking})>[];

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          attempts.add((
            model: model,
            schema: responseSchema,
            includeThinking: includeThinking,
          ));

          if (model == 'gemini-3.5-flash-lite') {
            throw ServerException('Unavailable');
          }

          return jsonEncode({
            'transcript': 'قهوة ب 50',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'قهوة',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'قهوة ب 50',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final result = await parser.parseAudio(audioFile);

        expect(result, isNotNull);
        expect(attempts.length, 2);
        for (final attempt in attempts) {
          expect(attempt.schema, GeminiExpenseParser.audioAiLogicSchema);
          expect(attempt.includeThinking, isTrue);
        }
      },
    );

    test(
      '3. Truncated JSON is treated as a failure and moves to backup',
      () async {
        final requestedModels = <String>[];

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          requestedModels.add(model);

          if (model == 'gemini-3.5-flash-lite') {
            return '{"transcript":"فطار ب 50","operations":[{"amount_egp":50';
          }

          return jsonEncode({
            'transcript': 'فطار ب 50',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'فطار',
                'category_name': 'أكل',
                'is_new_category': false,
                'source_text': 'فطار ب 50',
                'confidence': 0.98,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final result = await parser.parseAudio(audioFile);

        expect(result, isNotNull);
        expect(result!.operations.length, 1);
        expect(result.operations.first.amount, 50);
        expect(requestedModels.length, 2);
        expect(requestedModels[0], 'gemini-3.5-flash-lite');
        expect(requestedModels[1], 'gemini-3.6-flash');
      },
    );

    test('4. Offline goes local immediately without sending audio', () async {
      int transportRequestCount = 0;

      final transport = _FakeGeminiAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        transportRequestCount++;
        throw ServerException('Server error');
      });

      final parser = GeminiExpenseParser(audioTransport: transport)
        ..isOfflineForTesting = true;

      final result = await parser.parseAudio(audioFile);

      expect(result, isNull);
      expect(transportRequestCount, equals(0));

      const fallbackSpeechText = 'اشتريت قهوة بخمسين وركبت اوبر بتلاتين';
      final localOps = EgyptianExpenseParser.parse(fallbackSpeechText);
      expect(localOps.length, equals(2));
      expect(localOps[0].amount, equals(50));
      expect(localOps[0].category, equals('مشروبات وكافيهات'));
      expect(localOps[1].amount, equals(30));
      expect(localOps[1].category, equals('مواصلات'));
    });

    test(
      '5. When both Gemini models fail, parseAudio returns null and local parser handles text fallback',
      () async {
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          throw ServerException('Service unavailable');
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final geminiResult = await parser.parseAudio(audioFile);

        expect(geminiResult, isNull);

        const sentence = 'اشتريت قهوة بخمسين وركبت اوبر بتلاتين';
        final localOps = EgyptianExpenseParser.parse(sentence);

        expect(localOps.length, equals(2));
        expect(localOps[0].amount, equals(50));
        expect(localOps[0].description, contains('قهوة'));
        expect(localOps[1].amount, equals(30));
        expect(
          localOps[1].description,
          anyOf(contains('أوبر'), contains('اوبر')),
        );
      },
    );

    test(
      '6. A thinking-related error retries the same model once without thinking',
      () async {
        final attempts = <({String model, bool includeThinking})>[];

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          attempts.add((model: model, includeThinking: includeThinking));

          if (attempts.length == 1) {
            throw ServerException(
              'Invalid JSON payload received. Unknown name "thinkingLevel" at generation_config.thinking_config',
            );
          }

          return jsonEncode({
            'transcript': 'غدا ب 120 جنيه',
            'operations': [
              {
                'amount_egp': 120,
                'description': 'غدا',
                'category_name': 'أكل',
                'is_new_category': false,
                'source_text': 'غدا ب 120 جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final result = await parser.parseAudio(audioFile);

        expect(result, isNotNull);
        expect(result!.operations.length, 1);
        expect(result.operations.first.amount, 120);

        // Retried the SAME primary model once (backup model was NOT called)
        expect(attempts.length, 2);
        expect(attempts[0].model, 'gemini-3.5-flash-lite');
        expect(attempts[0].includeThinking, isTrue);
        expect(attempts[1].model, 'gemini-3.5-flash-lite');
        expect(attempts[1].includeThinking, isFalse);
      },
    );

    test(
      '7. Slow DNS does not block the request (4s timeout proceeds to transport call)',
      () async {
        int transportCallCount = 0;

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          transportCallCount++;
          return jsonEncode({
            'transcript': 'مواصلات ب 25',
            'operations': [
              {
                'amount_egp': 25,
                'description': 'مواصلات',
                'category_name': 'مواصلات',
                'is_new_category': false,
                'source_text': 'مواصلات ب 25',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(
          audioTransport: transport,
          dnsLookup: (_) async {
            await Future<void>.delayed(const Duration(seconds: 5));
            return [];
          },
        );

        final result = await parser.parseAudio(audioFile);

        expect(transportCallCount, 1);
        expect(result, isNotNull);
        expect(result!.operations.length, 1);
        expect(result.operations.first.amount, 25);
      },
    );

    test('8. Valid answer with 3 expenses is parsed completely', () async {
      final transport = _FakeGeminiAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        return jsonEncode({
          'transcript': 'ركبت اوبر ب 70 وجبت غدا ب 200 وشربت قهوة ب 55',
          'operations': [
            {
              'amount_egp': 70,
              'description': 'أوبر',
              'category_name': 'مواصلات',
              'is_new_category': false,
              'source_text': 'ركبت اوبر ب 70',
              'confidence': 0.98,
              'needs_review': false,
            },
            {
              'amount_egp': 200,
              'description': 'غدا',
              'category_name': 'أكل',
              'is_new_category': false,
              'source_text': 'وجبت غدا ب 200',
              'confidence': 0.98,
              'needs_review': false,
            },
            {
              'amount_egp': 55,
              'description': 'قهوة',
              'category_name': 'مشروبات وكافيهات',
              'is_new_category': false,
              'source_text': 'وشربت قهوة ب 55',
              'confidence': 0.98,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNotNull);
      expect(result!.operations.length, 3);
      expect(result.operations[0].amount, 70);
      expect(result.operations[0].description, 'أوبر');
      expect(result.operations[0].category, 'مواصلات');
      expect(result.operations[1].amount, 200);
      expect(result.operations[1].description, 'غدا');
      expect(result.operations[1].category, 'أكل');
      expect(result.operations[2].amount, 55);
      expect(result.operations[2].description, 'قهوة');
      expect(result.operations[2].category, 'مشروبات وكافيهات');
    });
  });

  group('Voice Failure Retry Dialog Widget Tests', () {
    late AppDatabase db;
    late Directory tempDir;
    late File audioFile;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
      final currentYm =
          ArabicDateHelper.formatYearMonthKey(nowCairo.year, nowCairo.month);
      await ExpenseRepositoryImpl(db).setMonthBudget(
        yearMonth: currentYm,
        amount: 1000000, // 10,000 EGP
      );
      tempDir = Directory.systemTemp.createTempSync();
      audioFile = File('${tempDir.path}/test_voice_ui.m4a');
      audioFile.writeAsBytesSync(List.filled(200, 1));
    });

    tearDown(() async {
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Widget buildHost(ProviderContainer container, {required Widget child}) {
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets(
      '9. When both models fail, shows retry dialog and NEVER opens empty VoiceExpenseReviewSheet',
      (tester) async {
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          throw ServerException('Service unavailable');
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          buildHost(
            container,
            child: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          unawaited(
            container
                .read(voiceRecordingProvider.notifier)
                .processAudioFile(audioFile.path, context: hostContext),
          );
          for (int i = 0; i < 30; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            if (!container.read(voiceIsAnalyzingProvider) && i >= 2) {
              break;
            }
          }
        });
        await tester.pumpAndSettle();

        expect(find.byType(VoiceExpenseReviewSheet), findsNothing);
        expect(find.text('الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'), findsOneWidget);
        expect(find.text('إعادة المحاولة'), findsOneWidget);
        expect(find.text('إلغاء'), findsOneWidget);

        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();

        expect(find.byType(VoiceExpenseReviewSheet), findsNothing);
        expect(find.text('الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'), findsNothing);
      },
    );

    testWidgets(
      '10. Tapping retry in retry dialog re-runs processAudioFile and opens review sheet on success',
      (tester) async {
        int requestBatch = 0;
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          // First 2 calls (primary + backup) fail; 3rd call (retry) succeeds
          requestBatch++;
          if (requestBatch <= 2) {
            throw ServerException('Temporary failure');
          }

          return jsonEncode({
            'transcript': 'فطار ب 80 جنيه',
            'operations': [
              {
                'amount_egp': 80,
                'description': 'فطار',
                'category_name': 'أكل',
                'is_new_category': false,
                'source_text': 'فطار ب 80 جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          buildHost(
            container,
            child: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          unawaited(
            container
                .read(voiceRecordingProvider.notifier)
                .processAudioFile(audioFile.path, context: hostContext),
          );
          for (int i = 0; i < 30; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            if (!container.read(voiceIsAnalyzingProvider) && i >= 2) {
              break;
            }
          }
        });
        await tester.pumpAndSettle();

        expect(find.text('الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'), findsOneWidget);
        expect(find.byType(VoiceExpenseReviewSheet), findsNothing);

        await tester.tap(find.text('إعادة المحاولة'));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        });
        await tester.pumpAndSettle();

        expect(find.byType(VoiceExpenseReviewSheet), findsOneWidget);
        expect(find.text('الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'), findsNothing);

        Navigator.of(
          tester.element(find.byType(VoiceExpenseReviewSheet)),
        ).pop();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '11. Zero operations (even when isFromShortcut is true) shows retry dialog and NEVER opens empty review sheet',
      (tester) async {
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': 'كلام فاضي',
            'operations': [],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          buildHost(
            container,
            child: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          unawaited(
            container
                .read(voiceRecordingProvider.notifier)
                .processAudioFile(
                  audioFile.path,
                  context: hostContext,
                  isFromShortcut: true,
                ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 250));
        });
        await tester.pumpAndSettle();

        expect(find.text('تعذر الاتصال، حاول تاني'), findsOneWidget);
        expect(find.byType(VoiceExpenseReviewSheet), findsNothing);

        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();

        expect(find.text('تعذر الاتصال، حاول تاني'), findsNothing);
      },
    );

    testWidgets(
      '12. Shortcut or skipVoiceReview with a needs-review operation (unverified amount) opens review sheet and does NOT auto-save',
      (tester) async {
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': 'فطار ب 80 وحاجة تانية',
            'operations': [
              {
                'amount_egp': 80,
                'description': 'فطار',
                'category_name': 'أكل',
                'is_new_category': false,
                'source_text': 'فطار ب 80',
                'confidence': 0.99,
                'needs_review': false,
              },
              {
                // Hallucinated amount NOT in transcript, even with high confidence
                'amount_egp': 999,
                'description': 'حاجة تانية',
                'category_name': 'أخرى',
                'is_new_category': false,
                'source_text': 'حاجة تانية',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
            skipVoiceReviewProvider.overrideWithValue(true),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          buildHost(
            container,
            child: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          unawaited(
            container
                .read(voiceRecordingProvider.notifier)
                .processAudioFile(
                  audioFile.path,
                  context: hostContext,
                  isFromShortcut: true,
                ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 250));
        });
        await tester.pumpAndSettle();

        // Review sheet opened, nothing auto-saved
        expect(find.byType(VoiceExpenseReviewSheet), findsOneWidget);
        expect(find.text('محتاج مراجعة ⚠️'), findsOneWidget);
        final savedBefore = await db.select(db.transactions).get();
        expect(savedBefore, isEmpty);

        // Save button is disabled while second operation has empty cleared amount
        final saveBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'حفظ الكل'),
        );
        expect(saveBtn.onPressed, isNull);

        Navigator.of(
          tester.element(find.byType(VoiceExpenseReviewSheet)),
        ).pop();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '13. All-clear shortcut operations auto-save to DB without opening review sheet',
      (tester) async {
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': 'قهوة بخمسين جنيه',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'قهوة',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'قهوة بخمسين جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          buildHost(
            container,
            child: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await container
              .read(voiceRecordingProvider.notifier)
              .processAudioFile(
                audioFile.path,
                context: hostContext,
                isFromShortcut: true,
              )
              .timeout(const Duration(seconds: 5));
        });
        await tester.pump();

        expect(find.byType(VoiceExpenseReviewSheet), findsNothing);
        final saved = await db.select(db.transactions).get();
        expect(saved.length, 1);
        expect(saved.first.amount, 5000);
        expect(saved.first.description, 'قهوة');

        // Also ensure shortcut snackbar auto-dismisses after 5s
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('تراجع'), findsNothing);
      },
    );

    testWidgets(
      '13c. Shortcut auto-save shows insufficient balance dialog when budget is too low, skips save, and dismisses cleanly',
      (tester) async {
        final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
        final currentYm =
            ArabicDateHelper.formatYearMonthKey(nowCairo.year, nowCairo.month);
        await ExpenseRepositoryImpl(db).setMonthBudget(
          yearMonth: currentYm,
          amount: 2000, // 20 EGP < 50 EGP
        );

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': 'قهوة بخمسين جنيه',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'قهوة',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'قهوة بخمسين جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          buildHost(
            container,
            child: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        late Future<void> processFuture;
        await tester.runAsync(() async {
          processFuture = container
              .read(voiceRecordingProvider.notifier)
              .processAudioFile(
                audioFile.path,
                context: hostContext,
                isFromShortcut: true,
              );
          await Future<void>.delayed(const Duration(milliseconds: 250));
        });
        await tester.pumpAndSettle();

        expect(find.text('المبلغ أكبر من الإجمالي المتوفر'), findsOneWidget);
        expect(await db.select(db.transactions).get(), isEmpty);

        await tester.tap(find.text('تمام، فهمت'));
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => processFuture.timeout(const Duration(seconds: 5)),
        );
        expect(find.text('المبلغ أكبر من الإجمالي المتوفر'), findsNothing);
      },
    );

    testWidgets(
      '13b. Shortcut undo snackbar auto-dismisses after 5s even when accessibleNavigation is enabled',
      (tester) async {
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': 'قهوة بخمسين جنيه',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'قهوة',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'قهوة بخمسين جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        late BuildContext hostContext;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(accessibleNavigation: true),
            child: buildHost(
              container,
              child: Builder(
                builder: (context) {
                  hostContext = context;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await container
              .read(voiceRecordingProvider.notifier)
              .processAudioFile(
                audioFile.path,
                context: hostContext,
                isFromShortcut: true,
              )
              .timeout(const Duration(seconds: 5));
        });
        await tester.pump();

        expect(find.text('تراجع'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        expect(find.text('تراجع'), findsNothing);
      },
    );

    testWidgets(
      '13d. Background auto-save without context sends generic notification without amount or name when save is skipped',
      (tester) async {
        final fakeNotif = _FakeVoiceNotificationService();
        NotificationService.testInstance = fakeNotif;
        addTearDown(() {
          NotificationService.testInstance = NotificationService.test();
        });

        final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
        final currentYm =
            ArabicDateHelper.formatYearMonthKey(nowCairo.year, nowCairo.month);
        await ExpenseRepositoryImpl(db).setMonthBudget(
          yearMonth: currentYm,
          amount: 2000, // 20 EGP < 50 EGP
        );

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': 'قهوة بخمسين جنيه',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'قهوة',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'قهوة بخمسين جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            geminiExpenseParserProvider.overrideWithValue(parser),
            audioRecordingServiceProvider.overrideWithValue(
              _FakeAudioRecordingService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.runAsync(() async {
          await container
              .read(voiceRecordingProvider.notifier)
              .processAudioFile(
                audioFile.path,
                context: null,
                isFromShortcut: true,
              )
              .timeout(const Duration(seconds: 5));
        });

        expect(await db.select(db.transactions).get(), isEmpty);
        expect(fakeNotif.notSavedCalls.length, equals(1));
        final notif = fakeNotif.notSavedCalls.single;
        expect(notif.body, contains('لم يتم حفظ المصروف'));
        expect(notif.body, contains('افتح التطبيق'));
        expect(RegExp(r'\d').hasMatch(notif.body), isFalse);
        expect(notif.body, isNot(contains('قهوة')));
      },
    );

    testWidgets(
      '14. VoiceExpenseReviewSheet shows yellow frame, warning badge, empty amount field, and disables save until valid',
      (tester) async {
        final savedCalls = <List<ParsedExpense>>[];
        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          buildHost(
            container,
            child: VoiceExpenseReviewSheet(
              initialExpenses: const [
                ParsedExpense(
                  amount: null,
                  description: 'قهوة',
                  category: 'أكل',
                  confidence: 0.99,
                  isAmountCleared: true,
                  needsReviewFlag: true,
                ),
              ],
              categories: const [
                CategoryItem(
                  id: 1,
                  name: 'أكل',
                  icon: 'restaurant',
                  color: '#4E8B7A',
                ),
              ],
              onSave: (items) async {
                savedCalls.add(items);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('محتاج مراجعة ⚠️'), findsOneWidget);

        // Amber warning frame on the card
        final containers = tester.widgetList<Container>(
          find.byType(Container),
        );
        final hasAmberBorder = containers.any((c) {
          final dec = c.decoration;
          if (dec is BoxDecoration && dec.border is Border) {
            final top = (dec.border as Border).top;
            return top.color == Colors.amber.shade700;
          }
          return false;
        });
        expect(hasAmberBorder, isTrue);

        // Amount field starts empty and Save button is disabled
        final amountField = tester.widget<TextFormField>(
          find.widgetWithText(TextFormField, 'المبلغ بالجنيه'),
        );
        expect(amountField.controller?.text, isEmpty);

        var saveBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'حفظ الكل'),
        );
        expect(saveBtn.onPressed, isNull);

        // Entering a valid positive amount enables Save button and saves
        await tester.enterText(
          find.widgetWithText(TextFormField, 'المبلغ بالجنيه'),
          '120',
        );
        await tester.pumpAndSettle();

        saveBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'حفظ الكل'),
        );
        expect(saveBtn.onPressed, isNotNull);

        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ الكل'));
        await tester.pumpAndSettle();

        expect(savedCalls.length, 1);
        expect(savedCalls.first.first.amount, 120);
      },
    );
  });

  group('Goal Audio Parity Tests (25s/20s, thinking retry, backup failover)', () {
    late Directory tempDir;
    late File audioFile;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync();
      audioFile = File('${tempDir.path}/test_goal.m4a');
      audioFile.writeAsBytesSync(List.filled(200, 1));
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      '15. parseGoalAudio uses goalAiLogicSchema, includeThinking true, and retries same model on thinking error',
      () async {
        final attempts = <({String model, Schema schema, bool includeThinking})>[];

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          attempts.add((
            model: model,
            schema: responseSchema,
            includeThinking: includeThinking,
          ));

          if (attempts.length == 1) {
            throw ServerException('Invalid thinkingLevel parameter');
          }

          return jsonEncode({
            'transcript': 'عايز اشتري لابتوب بعشرين الف',
            'goal_name': 'لابتوب',
            'target_amount_egp': 20000,
            'icon': 'laptop',
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final result = await parser.parseGoalAudio(audioFile);

        expect(result, isNotNull);
        expect(result!.goalName, 'لابتوب');
        expect(result.targetAmountEgp, 20000);
        expect(attempts.length, 2);
        expect(attempts[0].model, 'gemini-3.5-flash-lite');
        expect(attempts[0].schema, GeminiExpenseParser.goalAiLogicSchema);
        expect(attempts[0].includeThinking, isTrue);
        expect(attempts[1].model, 'gemini-3.5-flash-lite');
        expect(attempts[1].schema, GeminiExpenseParser.goalAiLogicSchema);
        expect(attempts[1].includeThinking, isFalse);
      },
    );

    test(
      '16. parseGoalAudio treats truncated JSON as failure and fails over to backup model',
      () async {
        final requestedModels = <String>[];

        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          requestedModels.add(model);

          if (model == 'gemini-3.5-flash-lite') {
            return '{"transcript":"عايز';
          }

          return jsonEncode({
            'transcript': 'عربية ب 300000',
            'goal_name': 'عربية',
            'target_amount_egp': 300000,
            'icon': 'directions_car',
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final result = await parser.parseGoalAudio(audioFile);

        expect(result, isNotNull);
        expect(result!.goalName, 'عربية');
        expect(result.targetAmountEgp, 300000);
        expect(requestedModels.length, 2);
        expect(requestedModels[0], 'gemini-3.5-flash-lite');
        expect(requestedModels[1], 'gemini-3.6-flash');
      },
    );

    test(
      '17. parseGoalAudio uses 25s primary / 20s backup timeouts and fails over on TimeoutException',
      () async {
        expect(
          GeminiExpenseParser.attemptTimeoutForIndex(0),
          const Duration(seconds: 25),
        );
        expect(
          GeminiExpenseParser.attemptTimeoutForIndex(1),
          const Duration(seconds: 20),
        );

        final requestedModels = <({String model, Duration timeout})>[];
        final transport = _FakeGeminiAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          requestedModels.add((model: model, timeout: timeout));
          if (model == 'gemini-3.5-flash-lite') {
            throw TimeoutException('Simulated 25s primary timeout');
          }
          return jsonEncode({
            'transcript': 'سفر ب 15000',
            'goal_name': 'سفر',
            'target_amount_egp': 15000,
            'icon': 'flight',
          });
        });

        final parser = GeminiExpenseParser(audioTransport: transport);
        final result = await parser.parseGoalAudio(audioFile);

        expect(result, isNotNull);
        expect(result!.goalName, 'سفر');
        expect(result.targetAmountEgp, 15000);
        expect(requestedModels.length, 2);
        expect(requestedModels[0].model, 'gemini-3.5-flash-lite');
        expect(requestedModels[0].timeout, const Duration(seconds: 25));
        expect(requestedModels[1].model, 'gemini-3.6-flash');
        expect(requestedModels[1].timeout, const Duration(seconds: 20));
      },
    );
  });
}
