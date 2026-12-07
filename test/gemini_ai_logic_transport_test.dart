import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/utils/arabic_date_helper.dart';
import 'package:baqy/core/utils/cairo_time_helper.dart';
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
    required Duration timeout,
  }) _handler;

  final List<({String model, Duration timeout, String systemPrompt, String userText, int bytesLength})> calls = [];

  @override
  Future<String> sendAudio({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Duration timeout,
    int attemptNumber = 1,
    int totalAttempts = 1,
  }) {
    calls.add((
      model: model,
      timeout: timeout,
      systemPrompt: systemPrompt,
      userText: userText,
      bytesLength: audioBytes.length,
    ));
    return _handler(
      model: model,
      systemPrompt: systemPrompt,
      audioBytes: audioBytes,
      userText: userText,
      timeout: timeout,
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
  group('Gemini AI Logic Transport & Schema Tests', () {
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

    test('default compile-time flag USE_AI_LOGIC is false', () {
      expect(GeminiExpenseParser.useAiLogicFlag, isFalse);
      final parser = GeminiExpenseParser();
      expect(parser.useAiLogic, isFalse);
    });

    test('audioAiLogicSchema matches audioResponseSchema structure', () {
      final converted = GeminiExpenseParser.audioAiLogicSchema.toJson();
      final original = GeminiExpenseParser.audioResponseSchema;

      expect(converted['type'], equals(original['type']));
      expect(converted['required'], equals(original['required']));

      final convertedProps = converted['properties'] as Map<String, Object?>;
      final originalProps = original['properties'] as Map<String, dynamic>;
      expect(convertedProps.keys.toList(), equals(originalProps.keys.toList()));

      final convTranscript = convertedProps['transcript'] as Map<String, Object?>;
      final origTranscript = originalProps['transcript'] as Map<String, dynamic>;
      expect(convTranscript['type'], equals(origTranscript['type']));
      expect(convTranscript['description'], equals(origTranscript['description']));

      final convOps = convertedProps['operations'] as Map<String, Object?>;
      final origOps = originalProps['operations'] as Map<String, dynamic>;
      expect(convOps['type'], equals(origOps['type']));
      expect(convOps['description'], equals(origOps['description']));

      final convItem = convOps['items'] as Map<String, Object?>;
      final origItem = origOps['items'] as Map<String, dynamic>;
      expect(convItem['type'], equals(origItem['type']));
      expect(convItem['required'], equals(origItem['required']));

      final convItemProps = convItem['properties'] as Map<String, Object?>;
      final origItemProps = origItem['properties'] as Map<String, dynamic>;
      expect(convItemProps.keys.toList(), equals(origItemProps.keys.toList()));

      for (final key in origItemProps.keys) {
        final origField = origItemProps[key] as Map<String, dynamic>;
        final convField = convItemProps[key] as Map<String, Object?>;
        expect(convField['type'], equals(origField['type']), reason: 'type mismatch for $key');
        expect(convField['nullable'], equals(origField['nullable']), reason: 'nullable mismatch for $key');
        expect(convField['description'], equals(origField['description']), reason: 'description mismatch for $key');
      }

      final origNewCat = origItemProps['new_category'] as Map<String, dynamic>;
      final convNewCat = convItemProps['new_category'] as Map<String, Object?>;
      final origNewCatProps = origNewCat['properties'] as Map<String, dynamic>;
      final convNewCatProps = convNewCat['properties'] as Map<String, Object?>;
      expect(convNewCatProps.keys.toList(), equals(origNewCatProps.keys.toList()));
      expect(convNewCat['required'], isEmpty);
      for (final key in origNewCatProps.keys) {
        final origSub = origNewCatProps[key] as Map<String, dynamic>;
        final convSub = convNewCatProps[key] as Map<String, Object?>;
        expect(convSub['type'], equals(origSub['type']));
        expect(convSub['description'], equals(origSub['description']));
      }
    });

    test('fallback to backup model works with AI Logic transport', () async {
      final fakeTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required timeout,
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

      final parser = GeminiExpenseParser(
        useAiLogic: true,
        audioTransport: fakeTransport,
      );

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
      expect(fakeTransport.calls[0].bytesLength, 256);
      expect(fakeTransport.calls[0].systemPrompt, contains('سبانش لاتيه'));
    });

    test('maps QuotaExceeded from AI Logic transport to rateLimited when both models fail', () async {
      final fakeTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required timeout,
      }) async {
        throw QuotaExceeded('Quota exceeded');
      });

      final parser = GeminiExpenseParser(
        useAiLogic: true,
        audioTransport: fakeTransport,
      );

      final result = await parser.parseAudio(audioFile);

      expect(result, isNull);
      expect(fakeTransport.calls.length, 2);
      expect(parser.lastAudioError, GeminiAudioErrorType.rateLimited);
    });

    test('key check is skipped only when USE_AI_LOGIC is true (parser & warmUp)', () async {
      int warmUpCalls = 0;
      final mockClient = MockClient((request) async {
        warmUpCalls++;
        return http.Response('{}', 200);
      });

      final restTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required timeout,
      }) async => '{}');

      // When flag is false and apiKey is absent, parseAudio stops before transport
      final restParserNoKey = GeminiExpenseParser(
        useAiLogic: false,
        client: mockClient,
        apiKey: '',
        audioTransport: restTransport,
      );
      final restRes = await restParserNoKey.parseAudio(audioFile);
      expect(restRes, isNull);
      expect(restTransport.calls, isEmpty);

      // When flag is true and apiKey is absent, parseAudio proceeds to transport
      final aiTransport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required timeout,
      }) async {
        return jsonEncode({
          'transcript': 'فطار ب 30 جنيه',
          'operations': [
            {
              'amount_egp': 30,
              'description': 'فطار',
              'category_name': 'أكل',
              'is_new_category': false,
              'source_text': 'فطار ب 30 جنيه',
              'confidence': 0.99,
              'needs_review': false,
            },
          ],
        });
      });

      final aiParserNoKey = GeminiExpenseParser(
        useAiLogic: true,
        client: mockClient,
        apiKey: '',
        audioTransport: aiTransport,
      );
      await aiParserNoKey.warmUp();
      expect(warmUpCalls, 0);

      final aiRes = await aiParserNoKey.parseAudio(audioFile);
      expect(aiRes, isNotNull);
      expect(aiRes!.operations.first.amount, 30);
      expect(aiTransport.calls.length, 1);

      // When flag is false and apiKey is present, warmUp performs GET
      final restParserWithKey = GeminiExpenseParser(
        useAiLogic: false,
        client: mockClient,
        apiKey: 'secret_key_for_warmup',
      );
      await restParserWithKey.warmUp();
      await Future<void>.delayed(Duration.zero);
      expect(warmUpCalls, 1);
    });

    testWidgets('VoiceRecordingNotifier skips key check only when useAiLogicProvider is true', (tester) async {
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
        required timeout,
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

      final parserNoKeyAi = GeminiExpenseParser(
        useAiLogic: true,
        apiKey: '',
        audioTransport: aiTransport,
      );

      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            audioRecordingServiceProvider.overrideWithValue(_DummyAudioRecordingService()),
            useAiLogicProvider.overrideWithValue(true),
            skipVoiceReviewProvider.overrideWithValue(true),
            geminiExpenseParserProvider.overrideWithValue(parserNoKeyAi),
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

    test('logs active transport line and never logs key, transcript, amounts, or names', () async {
      const secretKey = 'SECRET_GEMINI_KEY_VALUE_DO_NOT_LOG';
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
          required timeout,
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

        final aiParser = GeminiExpenseParser(
          useAiLogic: true,
          apiKey: secretKey,
          audioTransport: aiTransport,
        );
        await aiParser.parseAudio(audioFile);

        final restClient = MockClient((request) async {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'candidates': [
                  {
                    'finishReason': 'STOP',
                    'content': {
                      'parts': [
                        {
                          'text': jsonEncode({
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
                          }),
                        },
                      ],
                    },
                  },
                ],
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final restParser = GeminiExpenseParser(
          useAiLogic: false,
          apiKey: secretKey,
          client: restClient,
        );
        await restParser.parseAudio(audioFile);
      } finally {
        debugPrint = originalDebugPrint;
      }

      expect(
        logs.any((l) => l.contains('[GEMINI_TRANSPORT] Active transport: AI_LOGIC')),
        isTrue,
      );
      expect(
        logs.any((l) => l.contains('[GEMINI_TRANSPORT] Active transport: REST')),
        isTrue,
      );

      final combined = logs.join('\n');
      expect(combined, isNot(contains(secretKey)));
      expect(combined, isNot(contains('777')));
      expect(combined, isNot(contains('احمد')));
      expect(combined, isNot(contains(sensitiveTranscript)));
    });
  });
}
