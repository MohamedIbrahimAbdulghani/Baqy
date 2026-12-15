import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:baqy/core/constants/voice_limits.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/database/connection/account_database_manager.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/services/voice_daily_limit_service.dart';
import 'package:baqy/features/auth/data/services/local_data_wiper.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/data/services/audio_recording_service.dart';
import 'package:baqy/features/expenses/data/services/gemini_expense_parser.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:baqy/features/goals/presentation/providers/goal_providers.dart';
import 'package:baqy/features/home/presentation/widgets/home_speed_dial_fab.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  final List<({String model, Duration timeout})> calls = [];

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
    calls.add((model: model, timeout: timeout));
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

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  final List<({String title, String body})> notSavedCalls = [];
  final List<({String title, String body})> recordedCalls = [];

  @override
  Future<void> showExpenseNotSavedNotification({
    required String title,
    required String body,
  }) async {
    notSavedCalls.add((title: title, body: body));
  }

  @override
  Future<void> showExpenseRecordedNotification({
    required String title,
    required String body,
  }) async {
    recordedCalls.add((title: title, body: body));
  }

  @override
  Future<void> cancelAllNotifications() async {}
}

class _FakeAudioRecordingService implements AudioRecordingService {
  _FakeAudioRecordingService({this.audioFilePath});

  final String? audioFilePath;
  bool _recording = false;
  int startCallCount = 0;
  void Function()? savedSafetyWarning;
  void Function(String path)? savedMaxDurationReached;
  final _ampController = StreamController<double>.broadcast();

  @override
  Stream<double> get amplitudeStream => _ampController.stream;

  @override
  bool get isRecording => _recording;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<String?> startRecording({
    void Function()? onSafetyWarning,
    void Function(String path)? onMaxDurationReached,
  }) async {
    startCallCount++;
    _recording = true;
    savedSafetyWarning = onSafetyWarning;
    savedMaxDurationReached = onMaxDurationReached;
    return audioFilePath;
  }

  @override
  Future<String?> stopRecording() async {
    _recording = false;
    return audioFilePath;
  }

  @override
  Future<void> cancelRecording() async {
    _recording = false;
  }

  @override
  Future<void> dispose() async {
    await _ampController.close();
  }
}

class _FakeAudioRecorder implements AudioRecorder {
  bool started = false;
  bool stopped = false;

  @override
  Future<bool> hasPermission({bool request = true}) async => true;

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    started = true;
    File(path).writeAsBytesSync(List.filled(200, 1));
  }

  @override
  Future<String?> stop() async {
    stopped = true;
    return null;
  }

  @override
  Future<Amplitude> getAmplitude() async => Amplitude(current: -20, max: 0);

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeActiveUserIdNotifier extends ActiveUserIdNotifier {
  _FakeActiveUserIdNotifier(this._uid);
  final String? _uid;
  @override
  String? build() => _uid;
}

class _FakeAccountDatabaseManager extends AccountDatabaseManager {
  @override
  Future<void> deleteAllLocalDatabases() async {}
}

class _FakeSecureStorage extends FlutterSecureStorage {
  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('baqy_voice_limits_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getTemporaryDirectory' ||
          call.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });
  });

  tearDownAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  File createTempAudioFile([String name = 'test_audio.m4a']) {
    final f = File('${tempDir.path}/$name');
    f.writeAsBytesSync(List<int>.filled(200, 1));
    return f;
  }

  group('Part 1 & 2: Models, Timeouts, Failover & Error Messages', () {
    test('1. Model order is gemini-3.5-flash-lite -> gemini-3.6-flash with 25s/20s and 40s/30s for >45s audio', () async {
      expect(GeminiExpenseParser.modelName, 'gemini-3.5-flash-lite');
      expect(GeminiExpenseParser.backupModelName, 'gemini-3.6-flash');
      expect(GeminiExpenseParser.attemptTimeoutForIndex(0), const Duration(seconds: 25));
      expect(GeminiExpenseParser.attemptTimeoutForIndex(1), const Duration(seconds: 20));
      expect(
        GeminiExpenseParser.attemptTimeoutForIndex(0, audioDurationSeconds: 46),
        const Duration(seconds: 40),
      );
      expect(
        GeminiExpenseParser.attemptTimeoutForIndex(1, audioDurationSeconds: 46),
        const Duration(seconds: 30),
      );

      final audioFile = createTempAudioFile('long_audio.m4a');
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (model == 'gemini-3.5-flash-lite') {
          throw QuotaExceeded('429');
        }
        return jsonEncode({
          'transcript': 'قهوة ب 40 جنيه',
          'operations': [
            {
              'amount_egp': 40,
              'description': 'قهوة',
              'category_name': 'مشروبات وكافيهات',
              'is_new_category': false,
              'source_text': 'قهوة ب 40 جنيه',
              'confidence': 0.99,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      final result = await parser.parseAudio(audioFile, audioDurationSeconds: 50);

      expect(result, isNotNull);
      expect(transport.calls.length, 2);
      expect(transport.calls[0].model, 'gemini-3.5-flash-lite');
      expect(transport.calls[0].timeout, const Duration(seconds: 40));
      expect(transport.calls[1].model, 'gemini-3.6-flash');
      expect(transport.calls[1].timeout, const Duration(seconds: 30));
    });

    test('2. 429 on primary moves to backup at once', () async {
      final audioFile = createTempAudioFile('429_primary.m4a');
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (model == GeminiExpenseParser.modelName) {
          throw QuotaExceeded('429 rate limit');
        }
        return jsonEncode({
          'transcript': 'فطار ب 60 جنيه',
          'operations': [
            {
              'amount_egp': 60,
              'description': 'فطار',
              'category_name': 'أكل',
              'is_new_category': false,
              'source_text': 'فطار ب 60 جنيه',
              'confidence': 0.99,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNotNull);
      expect(transport.calls.map((c) => c.model).toList(), [
        'gemini-3.5-flash-lite',
        'gemini-3.6-flash',
      ]);
    });

    test('3. 429 or 5xx on backup stops at once without retry', () async {
      final audioFile = createTempAudioFile('5xx_backup.m4a');
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (model == GeminiExpenseParser.modelName) {
          throw QuotaExceeded('429');
        }
        throw ServerException('503 Service Unavailable');
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNull);
      expect(transport.calls.length, 2);
      expect(parser.lastAudioError, GeminiAudioErrorType.rateLimited);
      expect(
        parser.lastErrorMessage,
        'الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.',
      );
    });

    testWidgets('4. Retry dialog distinguishes offline vs busy (429/5xx/timeout)', (tester) async {
      final audioFile = createTempAudioFile('retry_err.m4a');
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        throw TimeoutException('Timed out');
      });

      final parser = GeminiExpenseParser(audioTransport: transport);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(_FakeAudioRecordingService()),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_err')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Case A: Timeout -> busy message
      final container = ProviderScope.containerOf(capturedCtx);
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 2) break;
        }
      });
      await tester.pumpAndSettle();
      expect(
        find.text('الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'),
        findsOneWidget,
      );
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      // Case B: Offline -> connection error message
      parser.isOfflineForTesting = true;
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 2) break;
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('تعذر الاتصال، حاول تاني'), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
    });

    testWidgets('5. Mic is disabled while processing (voiceIsAnalyzingProvider)', (tester) async {
      final audioFile = createTempAudioFile('mic_disable.m4a');
      final fakeAudio = _FakeAudioRecordingService(audioFilePath: audioFile.path);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(fakeAudio),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_mic')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: HomeSpeedDialFab());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      container.read(voiceIsAnalyzingProvider.notifier).setVal(true);
      await tester.pump();

      await container.read(voiceRecordingProvider.notifier).startRecording(context: capturedCtx);
      expect(fakeAudio.startCallCount, 0);
      expect(find.byIcon(Icons.mic_none_rounded), findsNothing);
    });
  });

  group('Part 3: Recording Length Limits & Elapsed Counter', () {
    test('6. 40-second recording is never stopped early (max is 120s)', () async {
      expect(voiceMaxSeconds, 120);
      expect(voiceWarningSeconds, 105);

      final fakeRecorder = _FakeAudioRecorder();
      final service = RecordAudioRecordingService(
        recorder: fakeRecorder,
        warningDuration: const Duration(seconds: voiceWarningSeconds),
        maxDuration: const Duration(seconds: voiceMaxSeconds),
      );
      addTearDown(service.dispose);

      bool maxReached = false;
      final path = await service.startRecording(
        onMaxDurationReached: (_) => maxReached = true,
      );
      expect(path, isNotNull);
      expect(service.isRecording, isTrue);

      // Even after a brief async wait, recording continues (not cut at 20s/30s/40s)
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(service.isRecording, isTrue);
      expect(maxReached, isFalse);

      await service.cancelRecording();
    });

    testWidgets('7 & 8. Elapsed counter shows Arabic-Indic mm:ss and 105s warning hint', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  capturedCtx = context;
                  return VoiceRecordingFocusedOverlay(
                    onStop: () {},
                    onCancel: () {},
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final container = ProviderScope.containerOf(capturedCtx);
      container.read(voiceRecordingDurationProvider.notifier).setVal(40);
      await tester.pump();
      expect(find.text('00:40'), findsOneWidget);
      expect(find.text('باقي 15 ثانية'), findsNothing);

      container.read(voiceRecordingDurationProvider.notifier).setVal(105);
      await tester.pump();
      expect(find.text('01:45'), findsOneWidget);
      expect(find.text('باقي 15 ثانية'), findsOneWidget);
    });

    testWidgets('9. At 120 seconds recording stops, processes audio normally (not discarded), and shows note', (tester) async {
      final audioFile = createTempAudioFile('max_120s.m4a');
      final fakeAudio = _FakeAudioRecordingService(audioFilePath: audioFile.path);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseRepositoryImpl(db);
      final nowCairo = DateTime.now();
      final ym = '${nowCairo.year}-${nowCairo.month.toString().padLeft(2, '0')}';
      await repo.setMonthBudget(yearMonth: ym, amount: 1000000);

      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        return jsonEncode({
          'transcript': 'غدا ب 150 جنيه',
          'operations': [
            {
              'amount_egp': 150,
              'description': 'غدا',
              'category_name': 'أكل',
              'is_new_category': false,
              'source_text': 'غدا ب 150 جنيه',
              'confidence': 0.99,
              'needs_review': false,
            },
          ],
        });
      });

      final parser = GeminiExpenseParser(audioTransport: transport);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(fakeAudio),
            geminiExpenseParserProvider.overrideWithValue(parser),
            skipVoiceReviewProvider.overrideWithValue(true),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_120s')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      await container.read(voiceRecordingProvider.notifier).startRecording(context: capturedCtx);
      expect(container.read(voiceRecordingProvider), isTrue);

      container.read(voiceRecordingDurationProvider.notifier).setVal(120);
      await tester.runAsync(() async {
        fakeAudio.savedMaxDurationReached?.call(audioFile.path);
        for (int i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 3) break;
        }
      });
      await tester.pumpAndSettle();

      // Audio was processed (not discarded) and saved
      expect(transport.calls.length, 1);
      expect(transport.calls.first.timeout, const Duration(seconds: 40));
      expect(find.text('وقفنا التسجيل عند دقيقتين'), findsOneWidget);
      final txs = await db.select(db.transactions).get();
      expect(txs.length, 1);
      expect(txs.first.amount, 15000);
    });
  });

  group('Part 4: Daily Voice Limit (10/day per account, Cairo midnight)', () {
    test('13 & 14. Resets at Cairo midnight (fake clock across day boundary) and is per account', () async {
      // 2026-12-13 21:59:59 UTC = 2026-12-13 23:59:59 Africa/Cairo (winter UTC+2)
      DateTime fakeNow = DateTime.utc(2026, 12, 13, 21, 59, 59);
      final service = VoiceDailyLimitService(clock: () => fakeNow);

      await service.incrementUsedToday('uid_a');
      await service.incrementUsedToday('uid_a');
      expect(await service.getUsedToday('uid_a'), 2);
      expect(await service.getRemainingToday('uid_a'), 3);
      expect(await service.getUsedToday('uid_b'), 0);

      // Cross Cairo midnight: 2026-12-13 22:00:00 UTC = 2026-12-14 00:00:00 Africa/Cairo
      fakeNow = DateTime.utc(2026, 12, 13, 22, 0, 0);
      expect(await service.getUsedToday('uid_a'), 0);
      expect(await service.getRemainingToday('uid_a'), 5);
    });

    test('19. Account deletion (LocalDataWiper.wipeAll) wipes the counter', () async {
      final service = VoiceDailyLimitService();
      await service.incrementUsedToday('uid_del');
      expect(await service.getUsedToday('uid_del'), 1);

      bool widgetCleared = false;
      final wiper = LocalDataWiper(
        databaseManager: _FakeAccountDatabaseManager(),
        secureStorage: _FakeSecureStorage(),
        notificationService: _FakeNotificationService(),
        tempDirProvider: () async => tempDir,
        clearWidgetPendingAudio: () async {},
        clearWidgetVoiceLimit: () async {
          widgetCleared = true;
        },
      );
      await wiper.wipeAll();

      expect(widgetCleared, isTrue);
      expect(await service.getUsedToday('uid_del'), 0);
    });

    testWidgets('10, 11, 12. Multi-item counts once; failed & unsupported-only do not count; retry counts once', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseRepositoryImpl(db);
      final nowCairo = DateTime.now();
      final ym = '${nowCairo.year}-${nowCairo.month.toString().padLeft(2, '0')}';
      await repo.setMonthBudget(yearMonth: ym, amount: 1000000);

      int mode = 0; // 0: multi-item, 1: unsupported-only, 2: fail 503, 3: succeed on retry
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        if (mode == 0) {
          return jsonEncode({
            'transcript': 'فطار ب 50 وقهوة ب 30 ومواصلات ب 20',
            'operations': [
              {
                'amount_egp': 50,
                'description': 'فطار',
                'category_name': 'أكل',
                'is_new_category': false,
                'source_text': 'فطار ب 50',
                'confidence': 0.99,
                'needs_review': false,
              },
              {
                'amount_egp': 30,
                'description': 'قهوة',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'قهوة ب 30',
                'confidence': 0.99,
                'needs_review': false,
              },
              {
                'amount_egp': 20,
                'description': 'مواصلات',
                'category_name': 'مواصلات',
                'is_new_category': false,
                'source_text': 'مواصلات ب 20',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        } else if (mode == 1) {
          return jsonEncode({
            'transcript': 'عليّ دين 500 جنيه',
            'operations': [
              {
                'amount_egp': 500,
                'description': 'دين',
                'category_name': 'ديون وأقساط',
                'is_new_category': false,
                'source_text': 'دين 500',
                'confidence': 0.99,
                'needs_review': false,
                'kind': 'debt',
              },
            ],
          });
        } else if (mode == 2) {
          throw ServerException('503');
        } else {
          return jsonEncode({
            'transcript': 'شاي ب 15 جنيه',
            'operations': [
              {
                'amount_egp': 15,
                'description': 'شاي',
                'category_name': 'مشروبات وكافيهات',
                'is_new_category': false,
                'source_text': 'شاي ب 15 جنيه',
                'confidence': 0.99,
                'needs_review': false,
              },
            ],
          });
        }
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      late BuildContext capturedCtx;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(repo),
            audioRecordingServiceProvider.overrideWithValue(_FakeAudioRecordingService()),
            geminiExpenseParserProvider.overrideWithValue(parser),
            skipVoiceReviewProvider.overrideWithValue(true),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_count')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      final limitService = container.read(voiceDailyLimitServiceProvider);

      // Multi-item (3 items) -> counts ONCE
      final f1 = createTempAudioFile('multi.m4a');
      await tester.runAsync(() async {
        await container.read(voiceRecordingProvider.notifier).processAudioFile(
              f1.path,
              context: capturedCtx,
            );
      });
      await tester.pumpAndSettle();
      expect(await limitService.getUsedToday('user_count'), 1);

      // Unsupported-only -> does NOT count
      mode = 1;
      final f2 = createTempAudioFile('unsupp.m4a');
      await tester.runAsync(() async {
        await container.read(voiceRecordingProvider.notifier).processAudioFile(
              f2.path,
              context: capturedCtx,
            );
      });
      await tester.pumpAndSettle();
      expect(await limitService.getUsedToday('user_count'), 1);

      // Failed -> does NOT count; Retry -> succeeds and counts ONCE (total = 2)
      mode = 2;
      final f3 = createTempAudioFile('retry.m4a');
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                f3.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 2) break;
        }
      });
      await tester.pumpAndSettle();
      expect(await limitService.getUsedToday('user_count'), 1);

      mode = 3;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pumpAndSettle();
      expect(await limitService.getUsedToday('user_count'), 2);
    });

    testWidgets('15 & 17. At limit: no audio sent, manual-add button works, and background widget flow notifies without sending', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final fakeAudio = _FakeAudioRecordingService(audioFilePath: createTempAudioFile('blocked.m4a').path);
      final fakeNotif = _FakeNotificationService();
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        throw StateError('Should never send audio at limit');
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      late BuildContext capturedCtx;
      bool navigatedToAddExpense = false;

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) {
              return Consumer(
                builder: (ctx, ref, _) {
                  capturedCtx = ctx;
                  return const Scaffold(body: SizedBox());
                },
              );
            },
          ),
          GoRoute(
            path: '/add-expense',
            builder: (context, state) {
              navigatedToAddExpense = true;
              return const Scaffold(body: Text('MANUAL_ADD_SCREEN'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(fakeAudio),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_limit')),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      final limitService = container.read(voiceDailyLimitServiceProvider);
      for (int i = 0; i < dailyVoiceLimit; i++) {
        await limitService.incrementUsedToday('user_limit');
      }

      // Attempt startRecording at limit -> blocked, shows dialog with manual-add button
      unawaited(
        container.read(voiceRecordingProvider.notifier).startRecording(context: capturedCtx),
      );
      await tester.pumpAndSettle();

      expect(fakeAudio.startCallCount, 0);
      expect(transport.calls, isEmpty);
      expect(
        find.text('خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.'),
        findsOneWidget,
      );

      await tester.tap(find.text('سجّل يدوي'));
      await tester.pumpAndSettle();
      expect(navigatedToAddExpense, isTrue);
      expect(find.text('MANUAL_ADD_SCREEN'), findsOneWidget);

      // Background widget audio at limit -> no audio sent
      final prevNotif = NotificationService.instance;
      NotificationService.instance = fakeNotif;
      addTearDown(() => NotificationService.instance = prevNotif);

      final widgetFile = createTempAudioFile('baqy_widget_rec_1.m4a');
      await container.read(voiceRecordingProvider.notifier).processAudioFile(
            widgetFile.path,
            isFromShortcut: true,
            showAnalyzingOverlay: false,
          );
      expect(transport.calls, isEmpty);
      expect(
        fakeNotif.notSavedCalls.any((c) => c.body.contains('خلّصت تسجيلاتك الصوتية النهارده')),
        isTrue,
      );
    });

    testWidgets('16. Nothing counter-related while idle; tapping mic shows short-lived chip per remaining count (5..1) and fades after ~3s', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final audioFile = createTempAudioFile('chip_test.m4a');
      final fakeAudio = _FakeAudioRecordingService(audioFilePath: audioFile.path);
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async =>
          '{"transcript":"قهوة","is_multi_expense":false,"operations":[]}');
      final parser = GeminiExpenseParser(audioTransport: transport);

      final expectedChipTexts = <int, String>{
        5: 'لسه ليك 5 تسجيلات النهارده',
        4: 'لسه ليك 4 تسجيلات النهارده',
        3: 'لسه ليك 3 تسجيلات النهارده',
        2: 'لسه ليك تسجيلين النهارده',
        1: 'ده آخر تسجيل ليك النهارده',
      };

      for (final remaining in [5, 4, 3, 2, 1, 0]) {
        SharedPreferences.setMockInitialValues({});
        final uid = 'chip_user_$remaining';

        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(remaining),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
              audioRecordingServiceProvider.overrideWithValue(fakeAudio),
              geminiExpenseParserProvider.overrideWithValue(parser),
              activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier(uid)),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: HomeSpeedDialFab(key: ValueKey(remaining))),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final fabContext = tester.element(find.byType(HomeSpeedDialFab));
        final container = ProviderScope.containerOf(fabContext);
        final limitService = container.read(voiceDailyLimitServiceProvider);
        for (int i = 0; i < dailyVoiceLimit - remaining; i++) {
          await limitService.incrementUsedToday(uid);
        }
        container.invalidate(voiceRemainingTodayProvider);
        await tester.pumpAndSettle();

        // Open speed dial (idle) -> nothing counter-related shown
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        expect(find.textContaining('متبقي'), findsNothing);
        expect(find.textContaining('لسه ليك'), findsNothing);
        expect(find.textContaining('آخر تسجيل'), findsNothing);
        expect(find.textContaining('باقيلك'), findsNothing);

        // Tap mic to start recording
        await tester.tap(find.byIcon(Icons.mic_none_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        if (remaining == 0) {
          expect(find.textContaining('لسه ليك'), findsNothing);
          expect(find.textContaining('آخر تسجيل'), findsNothing);
          expect(find.text('سجّل يدوي'), findsOneWidget);
          // Dismiss dialog
          await tester.tap(find.text('موافق'));
          await tester.pumpAndSettle();
        } else {
          final expectedText = expectedChipTexts[remaining]!;
          expect(find.text(expectedText), findsOneWidget);
          // Recording started immediately without counting yet
          expect(await limitService.getRemainingToday(uid), remaining);

          // Wait ~3s + fade duration -> chip fades out and is removed
          await tester.pump(const Duration(seconds: 3));
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.text(expectedText), findsNothing);

          // Clean up active recording state before next iteration
          await container.read(voiceRecordingProvider.notifier).cancelRecording();
          await tester.pumpAndSettle();
        }
      }
    });

    testWidgets('18. Goal voice mode shares the daily counter', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final goalAudio = createTempAudioFile('goal_voice.m4a');
      final fakeAudio = _FakeAudioRecordingService(audioFilePath: goalAudio.path);

      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        return jsonEncode({
          'transcript': 'عايز احوش 20000 لموبايل',
          'goal_name': 'موبايل',
          'target_amount_egp': 20000,
          'icon': 'smartphone',
        });
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      late BuildContext capturedCtx;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            goalRepositoryProvider.overrideWithValue(GoalRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(fakeAudio),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_goal')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      final limitService = container.read(voiceDailyLimitServiceProvider);
      expect(await limitService.getUsedToday('user_goal'), 0);

      // Start & stop in goal mode -> increments shared counter
      await container.read(voiceRecordingProvider.notifier).startRecording(
            context: capturedCtx,
            mode: VoiceRecordingMode.goal,
          );
      await tester.runAsync(() async {
        await container.read(voiceRecordingProvider.notifier).stopRecording(context: capturedCtx);
      });
      await tester.pumpAndSettle();

      expect(await limitService.getUsedToday('user_goal'), 1);

      // Fill remaining 9 uses -> 10/10 -> goal mode is now blocked too
      for (int i = 1; i < dailyVoiceLimit; i++) {
        await limitService.incrementUsedToday('user_goal');
      }
      final callsBefore = fakeAudio.startCallCount;
      unawaited(
        container.read(voiceRecordingProvider.notifier).startRecording(
              context: capturedCtx,
              mode: VoiceRecordingMode.goal,
            ),
      );
      await tester.pumpAndSettle();
      expect(fakeAudio.startCallCount, callsBefore);
      expect(
        find.text('خلّصت تسجيلاتك الصوتية النهارده 🎙️ تقدر تسجّل يدوي دلوقتي، والصوت بيرجع بكره.'),
        findsOneWidget,
      );
    });
  });

  group('ThinkingConfig, Error Logging & bad_request Classification', () {
    test('thinkingConfigForModel selects minimal for gemini-3.*, budget 0 for gemini-2.5-*, and null otherwise', () {
      final g3 = GeminiExpenseParser.thinkingConfigForModel('gemini-3.6-flash');
      expect(g3, isNotNull);
      expect(g3!.thinkingLevel, ThinkingLevel.minimal);
      expect(g3.thinkingBudget, isNull);

      final g25Flash = GeminiExpenseParser.thinkingConfigForModel('gemini-2.5-flash');
      expect(g25Flash, isNotNull);
      expect(g25Flash!.thinkingBudget, 0);
      expect(g25Flash.thinkingLevel, isNull);

      final g25Lite = GeminiExpenseParser.thinkingConfigForModel('gemini-2.5-flash-lite');
      expect(g25Lite, isNotNull);
      expect(g25Lite!.thinkingBudget, 0);
      expect(g25Lite.thinkingLevel, isNull);

      expect(GeminiExpenseParser.thinkingConfigForModel('gemini-1.5-pro'), isNull);
      expect(GeminiExpenseParser.thinkingConfigForModel('gemini-2.5-flash', includeThinking: false), isNull);
    });

    test('400 / invalid-argument / not supported errors classify as bad_request, log runtimeType+200 chars only, and never log request content', () async {
      final audioFile = createTempAudioFile('bad_req.m4a');
      final longErrMsg = '400 invalid-argument: thinkingLevel is not supported on this model. ' + ('x' * 250);
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        throw ArgumentError(longErrMsg);
      });

      final logs = <String>[];
      final prevDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
      addTearDown(() => debugPrint = prevDebugPrint);

      final parser = GeminiExpenseParser(audioTransport: transport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNull);
      expect(parser.lastAudioError, GeminiAudioErrorType.badRequest);
      expect(parser.lastErrorMessage, 'الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.');
      expect(logs.any((l) => l.contains('[VOICE_DEBUG] Gemini failure TYPE: bad_request, HTTP: 400')), isTrue);
      expect(logs.any((l) => l.contains('[VOICE_DEBUG] Gemini failure TYPE: invalid JSON')), isFalse);

      final voiceErrorLogs = logs.where((l) => l.startsWith('[VOICE_ERROR] ')).toList();
      expect(voiceErrorLogs, isNotEmpty);
      for (final log in voiceErrorLogs) {
        expect(log, contains('ArgumentError'));
        // Prefix '[VOICE_ERROR] ArgumentError: ' + max 200 chars of message
        final msgPart = log.split('ArgumentError: ').last;
        expect(msgPart.length, lessThanOrEqualTo(200));
        expect(log, isNot(contains('حلّل التسجيل ده')));
        expect(log, isNot(contains('audio/mp4')));
      }
    });

    test('real JSON parse failure of successful response is still classified as invalid JSON', () async {
      final audioFile = createTempAudioFile('real_invalid_json.m4a');
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        return '{"transcript": "فطار", "operations": [';
      });

      final logs = <String>[];
      final prevDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
      addTearDown(() => debugPrint = prevDebugPrint);

      final parser = GeminiExpenseParser(audioTransport: transport);
      final result = await parser.parseAudio(audioFile);

      expect(result, isNull);
      expect(logs.any((l) => l.contains('[VOICE_DEBUG] Gemini failure TYPE: invalid JSON')), isTrue);
      expect(logs.any((l) => l.contains('bad_request')), isFalse);
    });

    testWidgets('bad_request shows busy message and does NOT count toward daily limit', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final audioFile = createTempAudioFile('bad_req_ui.m4a');

      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        throw ServerException('400 INVALID_ARGUMENT: not supported');
      });

      final parser = GeminiExpenseParser(audioTransport: transport);
      late BuildContext capturedCtx;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(_FakeAudioRecordingService()),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_bad_req')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 2) break;
        }
      });
      await tester.pumpAndSettle();

      expect(
        find.text('الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.'),
        findsOneWidget,
      );
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      final limitService = container.read(voiceDailyLimitServiceProvider);
      expect(await limitService.getUsedToday('user_bad_req'), 0);
    });
  });

  group('Voice Daily Limit Single-Count Regression Tests', () {
    testWidgets('22. One successful normal-mic recording via review sheet leaves 4 remaining', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseRepositoryImpl(db);
      final now = DateTime.now();
      await repo.setMonthBudget(
        yearMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
        amount: 1000000,
      );

      final audioFile = createTempAudioFile('single_ok.m4a');
      final fakeAudio = _FakeAudioRecordingService(audioFilePath: audioFile.path);
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async =>
          '{"transcript":"قهوة 50","is_multi_expense":false,"operations":[{"type":"expense","amount":50,"category":"أكل","description":"قهوة","source_text":"قهوة 50","confidence":0.95,"needs_review":false}]}');
      final parser = GeminiExpenseParser(audioTransport: transport);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(fakeAudio),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_single_ok')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: HomeSpeedDialFab());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      final limitService = container.read(voiceDailyLimitServiceProvider);
      expect(await limitService.getRemainingToday('user_single_ok'), 5);

      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (find.text('حفظ الكل').evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();

      await tester.tap(find.text('حفظ الكل'));
      await tester.pumpAndSettle();

      expect(await limitService.getUsedToday('user_single_ok'), 1);
      expect(await limitService.getRemainingToday('user_single_ok'), 4);

      // Next mic tap shows 4 remaining in the chip before counting
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('لسه ليك 4 تسجيلات النهارده'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 350));
      await container.read(voiceRecordingProvider.notifier).cancelRecording();
      await tester.pumpAndSettle();
    });

    testWidgets('23. Failed recording (or cancelled review) leaves remaining count unchanged at 5', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseRepositoryImpl(db);
      final now = DateTime.now();
      await repo.setMonthBudget(
        yearMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
        amount: 1000000,
      );

      final audioFile = createTempAudioFile('failed_rec.m4a');
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async =>
          throw Exception('network_failure'));
      final parser = GeminiExpenseParser(audioTransport: transport);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(_FakeAudioRecordingService()),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_failed_rec')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 2) break;
        }
      });
      await tester.pumpAndSettle();

      final limitService = container.read(voiceDailyLimitServiceProvider);
      expect(await limitService.getUsedToday('user_failed_rec'), 0);
      expect(await limitService.getRemainingToday('user_failed_rec'), 5);
    });

    testWidgets('24. Recording with several expenses counts only once', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseRepositoryImpl(db);
      final now = DateTime.now();
      await repo.setMonthBudget(
        yearMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
        amount: 1000000,
      );

      final audioFile = createTempAudioFile('multi_ops.m4a');
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async =>
          '{"transcript":"غدا 100 ومواصلات 50 وقهوة 30","is_multi_expense":true,"operations":['
          '{"type":"expense","amount":100,"category":"أكل","description":"غدا","source_text":"غدا 100","confidence":0.95,"needs_review":false},'
          '{"type":"expense","amount":50,"category":"مواصلات","description":"مواصلات","source_text":"مواصلات 50","confidence":0.95,"needs_review":false},'
          '{"type":"expense","amount":30,"category":"أكل","description":"قهوة","source_text":"قهوة 30","confidence":0.95,"needs_review":false}'
          ']}');
      final parser = GeminiExpenseParser(audioTransport: transport);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(_FakeAudioRecordingService()),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_multi_ops')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (find.text('حفظ الكل').evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();

      await tester.tap(find.text('حفظ الكل'));
      await tester.pumpAndSettle();

      final limitService = container.read(voiceDailyLimitServiceProvider);
      expect(await limitService.getUsedToday('user_multi_ops'), 1);
      expect(await limitService.getRemainingToday('user_multi_ops'), 4);
    });

    testWidgets('25. Retry of a pending recording counts only once when saved', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseRepositoryImpl(db);
      final now = DateTime.now();
      await repo.setMonthBudget(
        yearMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
        amount: 1000000,
      );

      final audioFile = createTempAudioFile('pending_retry.m4a');
      int callCount = 0;
      final transport = _FakeAudioTransport(({
        required model,
        required systemPrompt,
        required audioBytes,
        required userText,
        required responseSchema,
        required timeout,
        required includeThinking,
      }) async {
        callCount++;
        if (callCount <= 2) {
          throw Exception('temporary_error');
        }
        return '{"transcript":"فطار 40","is_multi_expense":false,"operations":[{"type":"expense","amount":40,"category":"أكل","description":"فطار","source_text":"فطار 40","confidence":0.95,"needs_review":false}]}';
      });
      final parser = GeminiExpenseParser(audioTransport: transport);

      late BuildContext capturedCtx;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepositoryImpl(db)),
            audioRecordingServiceProvider.overrideWithValue(_FakeAudioRecordingService()),
            geminiExpenseParserProvider.overrideWithValue(parser),
            activeUserIdProvider.overrideWith(() => _FakeActiveUserIdNotifier('user_pending_retry')),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedCtx = context;
                return const Scaffold(body: SizedBox());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(capturedCtx);
      final limitService = container.read(voiceDailyLimitServiceProvider);

      // First attempt fails -> 0 used, 5 remaining
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!container.read(voiceIsAnalyzingProvider) && i >= 2) break;
        }
      });
      await tester.pumpAndSettle();
      expect(await limitService.getUsedToday('user_pending_retry'), 0);

      // Retry pending recording -> succeeds & saves -> 1 used, 4 remaining
      await tester.runAsync(() async {
        unawaited(
          container.read(voiceRecordingProvider.notifier).processAudioFile(
                audioFile.path,
                context: capturedCtx,
              ),
        );
        for (int i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (find.text('حفظ الكل').evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();

      await tester.tap(find.text('حفظ الكل'));
      await tester.pumpAndSettle();

      expect(await limitService.getUsedToday('user_pending_retry'), 1);
      expect(await limitService.getRemainingToday('user_pending_retry'), 4);
    });
  });
}
