import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/core/utils/cairo_time_helper.dart';
import 'package:baqy/core/utils/goal_icon_helper.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/audio_recording_service.dart';
import 'package:baqy/features/expenses/data/services/gemini_expense_parser.dart';
import 'package:baqy/features/expenses/domain/models/category_item.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/l10n/app_localizations.dart';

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

  final List<
      ({
        String model,
        Duration timeout,
        String systemPrompt,
        String userText,
        Schema responseSchema,
        int bytesLength,
        bool includeThinking,
      })> calls = [];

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
    calls.add((
      model: model,
      timeout: timeout,
      systemPrompt: systemPrompt,
      userText: userText,
      responseSchema: responseSchema,
      bytesLength: audioBytes.length,
      includeThinking: includeThinking,
    ));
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

class _DummyAudioRecordingService implements AudioRecordingService {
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

void main() {
  group('Firebase AI Logic Permanent Transport Tests', () {
    late Directory tempDir;
    late File audioFile;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync();
      audioFile = File('${tempDir.path}/test_voice.m4a');
      audioFile.writeAsBytesSync(List<int>.filled(256, 7));
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('audioAiLogicSchema and goalAiLogicSchema define expected JSON structures', () {
      final audioJson = GeminiExpenseParser.audioAiLogicSchema.toJson();
      expect(audioJson['type'], 'OBJECT');
      expect(audioJson['required'], ['transcript', 'operations']);
      expect(audioJson['propertyOrdering'], ['transcript', 'operations']);

      final audioProps = audioJson['properties'] as Map<String, Object?>;
      expect(audioProps.keys.toList(), ['transcript', 'operations']);

      final ops = audioProps['operations'] as Map<String, Object?>;
      expect(ops['type'], 'ARRAY');
      final item = ops['items'] as Map<String, Object?>;
      expect(item['type'], 'OBJECT');
      expect(item['required'], [
        'description',
        'category_name',
        'is_new_category',
        'source_text',
        'confidence',
        'needs_review',
      ]);

      final itemProps = item['properties'] as Map<String, Object?>;
      expect(itemProps.keys.toList(), [
        'amount_egp',
        'description',
        'category_name',
        'is_new_category',
        'new_category',
        'quantity_text',
        'foreign_amount',
        'foreign_currency',
        'source_text',
        'confidence',
        'needs_review',
        'kind',
        'gamaeyaName',
      ]);
      expect((itemProps['kind'] as Map<String, Object?>)['enum'], [
        'expense',
        'income',
        'gamaeya_installment',
        'debt',
        'goal',
        'subscription',
        'expected_income',
        'other',
      ]);
      expect((itemProps['amount_egp'] as Map<String, Object?>)['nullable'], isTrue);
      expect((itemProps['new_category'] as Map<String, Object?>)['required'], isEmpty);

      final goalJson = GeminiExpenseParser.goalAiLogicSchema.toJson();
      expect(goalJson['type'], 'OBJECT');
      expect(goalJson['required'], [
        'transcript',
        'goal_name',
        'target_amount_egp',
        'icon',
      ]);
      expect(goalJson['propertyOrdering'], [
        'transcript',
        'goal_name',
        'target_amount_egp',
        'icon',
      ]);
      final goalProps = goalJson['properties'] as Map<String, Object?>;
      expect((goalProps['icon'] as Map<String, Object?>)['enum'], GoalIconHelper.allowedKeys);
    });

    test('parseAudio falls back to backup model via AI Logic transport', () async {
      final fakeTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (model == GeminiExpenseParser.modelName) {
          throw TimeoutException('Simulated primary timeout');
        }
        return jsonEncode({
          'transcript': 'قهوة ب 45 جنيه',
          'operations': [
            {
              'amount_egp': 45,
              'description': 'قهوة',
              'category_name': 'مشروبات وكافيهات',
              'is_new_category': false,
              'source_text': 'قهوة ب 45 جنيه',
              'confidence': 0.97,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: fakeTransport);

      final result = await parser.parseAudio(
        audioFile,
        categories: const [
          CategoryItem(
            id: 1,
            name: 'مشروبات وكافيهات',
            icon: 'coffee',
            color: '#6F4E37',
            isDefault: true,
            isArchived: false,
            sortOrder: 1,
            createdByAi: false,
          ),
        ],
        userRules: const [
          (id: 1, keyword: 'سبانش لاتيه', categoryName: 'مشروبات وكافيهات', categoryId: 1),
        ],
      );

      expect(result, isNotNull);
      expect(result!.operations.length, 1);
      expect(result.operations.first.amount, 45);
      expect(fakeTransport.calls.length, 2);
      expect(fakeTransport.calls[0].model, GeminiExpenseParser.modelName);
      expect(fakeTransport.calls[0].timeout, const Duration(seconds: 15));
      expect(fakeTransport.calls[1].model, GeminiExpenseParser.backupModelName);
      expect(fakeTransport.calls[1].timeout, const Duration(seconds: 10));
      expect(fakeTransport.calls[0].userText, 'حلّل التسجيل ده.');
      expect(fakeTransport.calls[0].responseSchema, GeminiExpenseParser.audioAiLogicSchema);
      expect(fakeTransport.calls[0].bytesLength, 256);
      expect(fakeTransport.calls[0].systemPrompt, contains('سبانش لاتيه'));
    });

    test('parseAudio retries same model without thinking on thinking-related FirebaseAIException', () async {
      final fakeTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (includeThinking) {
          throw ServerException('Unknown field thinkingLevel in thinkingConfig');
        }
        return jsonEncode({
          'transcript': 'فطار ب 40 جنيه',
          'operations': [
            {
              'amount_egp': 40,
              'description': 'فطار',
              'category_name': 'أكل',
              'is_new_category': false,
              'source_text': 'فطار ب 40 جنيه',
              'confidence': 0.99,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: fakeTransport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNotNull);
      expect(result!.operations.single.amount, 40);
      expect(fakeTransport.calls.length, 2);
      expect(fakeTransport.calls[0].model, GeminiExpenseParser.modelName);
      expect(fakeTransport.calls[0].includeThinking, isTrue);
      expect(fakeTransport.calls[1].model, GeminiExpenseParser.modelName);
      expect(fakeTransport.calls[1].includeThinking, isFalse);
    });

    test('parseGoalAudio uses same AI Logic transport, schema, and backup fallback', () async {
      final fakeTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (model == GeminiExpenseParser.modelName) {
          throw ServerException('Temporary primary error');
        }
        return jsonEncode({
          'transcript': 'عايز اشتري موبايل ب 15000',
          'goal_name': 'موبايل',
          'target_amount_egp': 15000,
          'icon': 'smartphone',
        });
      });

      final parser = GeminiExpenseParser(audioTransport: fakeTransport);
      final result = await parser.parseGoalAudio(audioFile);

      expect(result, isNotNull);
      expect(result!.goalName, 'موبايل');
      expect(result.targetAmountEgp, 15000);
      expect(fakeTransport.calls.length, 2);
      expect(fakeTransport.calls[0].model, GeminiExpenseParser.modelName);
      expect(fakeTransport.calls[0].responseSchema, GeminiExpenseParser.goalAiLogicSchema);
      expect(fakeTransport.calls[0].userText, 'حلّل هدف التحويش ده.');
      expect(fakeTransport.calls[1].model, GeminiExpenseParser.backupModelName);
    });

    test('maps QuotaExceeded from AI Logic transport to rateLimited when both models fail', () async {
      final fakeTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        throw QuotaExceeded('Quota exceeded');
      });

      final parser = GeminiExpenseParser(audioTransport: fakeTransport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNull);
      expect(fakeTransport.calls.length, 2);
      expect(parser.lastAudioError, GeminiAudioErrorType.rateLimited);
    });

    testWidgets('VoiceRecordingNotifier processes audio without any API key', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async => db.close());

      final nowCairo = CairoTimeHelper.toCairo(DateTime.now());
      final currentYm =
          ArabicDateHelper.formatYearMonthKey(nowCairo.year, nowCairo.month);
      await ExpenseRepositoryImpl(db).setMonthBudget(
        yearMonth: currentYm,
        amount: 1000000,
      );

      final aiTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        return jsonEncode({
          'transcript': 'غدا ب 90 جنيه',
          'operations': [
            {
              'amount_egp': 90,
              'description': 'غدا',
              'category_name': 'أكل',
              'is_new_category': false,
              'source_text': 'غدا ب 90 جنيه',
              'confidence': 0.99,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: aiTransport);

      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            audioRecordingServiceProvider.overrideWithValue(_DummyAudioRecordingService()),
            skipVoiceReviewProvider.overrideWithValue(true),
            geminiExpenseParserProvider.overrideWithValue(parser),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ar'),
            home: Consumer(
              builder: (context, ref, _) {
                capturedRef = ref;
                return const Scaffold(body: SizedBox.shrink());
              },
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        await capturedRef
            .read(voiceRecordingProvider.notifier)
            .processAudioFile(audioFile.path);
      });

      expect(aiTransport.calls.length, 1);
    });

    test('logs active transport line and never logs transcript, amounts, or names', () async {
      const sensitiveTranscript = 'اديت احمد 777 جنيه عشان الغدا';
      final logs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };

      try {
        final aiTransport = _FakeAudioTransport(({
          required model,
          required systemPrompt,
          required audioBytes,
          required userText,
          required responseSchema,
          required timeout,
          required includeThinking,
        }) async {
          return jsonEncode({
            'transcript': sensitiveTranscript,
            'operations': [
              {
                'amount_egp': 777,
                'description': 'غدا احمد',
                'category_name': 'أكل',
                'is_new_category': false,
                'source_text': sensitiveTranscript,
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        });

        final parser = GeminiExpenseParser(audioTransport: aiTransport);
        await parser.parseAudio(audioFile);
      } finally {
        debugPrint = originalDebugPrint;
      }

      expect(
        logs.any((l) => l.contains('[GEMINI_TRANSPORT] Active transport: AI_LOGIC')),
        isTrue,
      );

      final combined = logs.join('\n');
      expect(combined, isNot(contains('777')));
      expect(combined, isNot(contains('احمد')));
      expect(combined, isNot(contains(sensitiveTranscript)));
    });
  });
}
