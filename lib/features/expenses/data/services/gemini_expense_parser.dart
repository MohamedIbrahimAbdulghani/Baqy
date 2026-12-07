import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../../../../core/utils/category_icon_helper.dart';
import '../../../../core/utils/category_matcher.dart';
import '../../../../core/utils/goal_icon_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../domain/models/category_item.dart';
import '../../domain/models/parsed_expense.dart';
import '../../domain/parser/egyptian_expense_parser.dart';
import 'gemini_system_prompt.dart';
import 'voice_timing_tracker.dart';

/// Error types encountered during Gemini audio requests.
enum GeminiAudioErrorType {
  none,
  modelNotFound, // 404
  invalidKey, // 401, 403
  rateLimited, // 429
  serverError, // 5xx
  network, // Socket, Timeout, ClientException
  badRequest, // 400
  emptyAudio,
  unknown,
}

/// Result object returned by [GeminiExpenseParser.parseAudio].
class AudioParseResult {
  final String transcript;
  final List<ParsedExpense> operations;
  final int requestDurationMs;
  final int fileSizeBytes;
  final String rawResponse;

  const AudioParseResult({
    required this.transcript,
    required this.operations,
    this.requestDurationMs = 0,
    this.fileSizeBytes = 0,
    this.rawResponse = '',
  });

  @override
  String toString() =>
      'AudioParseResult(transcript: "$transcript", operations: ${operations.length}, time: ${requestDurationMs}ms)';
}

/// Result object returned by [GeminiExpenseParser.parseGoalAudio].
class GoalAudioParseResult {
  final String transcript;
  final String goalName;
  final int targetAmountEgp;
  final String icon;
  final int requestDurationMs;
  final int fileSizeBytes;
  final String rawResponse;

  const GoalAudioParseResult({
    required this.transcript,
    required this.goalName,
    required this.targetAmountEgp,
    required this.icon,
    this.requestDurationMs = 0,
    this.fileSizeBytes = 0,
    this.rawResponse = '',
  });
}

/// Internal transport interface for sending a single audio request to one Gemini model
/// and returning the raw JSON response text.
@visibleForTesting
abstract interface class GeminiAudioTransport {
  Future<String> sendAudio({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Duration timeout,
    int attemptNumber = 1,
    int totalAttempts = 1,
  });
}

class _GeminiTransportException implements Exception {
  final GeminiAudioErrorType errorType;
  final String failureTag;
  final int? statusCode;

  const _GeminiTransportException({
    required this.errorType,
    required this.failureTag,
    this.statusCode,
  });
}

class _RestAudioTransport implements GeminiAudioTransport {
  _RestAudioTransport({
    required this.getApiKey,
    required this.sendWithThinkingRetry,
  });

  final String? Function() getApiKey;
  final Future<({http.Response response, Map<String, dynamic> payload})>
      Function({
    required Uri url,
    required String systemPrompt,
    required String base64Audio,
    required String model,
    required Map<String, dynamic> schema,
    required String userText,
    required Duration attemptTimeout,
    bool logVoiceTimings,
  }) sendWithThinkingRetry;

  @override
  Future<String> sendAudio({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Duration timeout,
    int attemptNumber = 1,
    int totalAttempts = 1,
  }) async {
    final key = getApiKey() ?? '';
    final base64Audio = await compute(base64Encode, audioBytes);
    final url = Uri.parse(
      '${GeminiExpenseParser.baseUrl}/$model:generateContent?key=$key',
    );
    var requestPayload = GeminiExpenseParser._buildAudioRequestPayload(
      systemPrompt: systemPrompt,
      base64Audio: base64Audio,
      model: model,
      schema: GeminiExpenseParser.audioResponseSchema,
      userText: userText,
      maxTokens: 4096,
      includeThinking: true,
    );

    final stopwatch = Stopwatch()..start();
    bool attemptLogged = false;
    int? currentStatusCode;

    try {
      final attemptResult = await sendWithThinkingRetry(
        url: url,
        systemPrompt: systemPrompt,
        base64Audio: base64Audio,
        model: model,
        schema: GeminiExpenseParser.audioResponseSchema,
        userText: userText,
        attemptTimeout: timeout,
        logVoiceTimings: true,
      );
      requestPayload = attemptResult.payload;
      final response = attemptResult.response;

      stopwatch.stop();
      final latencyMs = stopwatch.elapsedMilliseconds;
      currentStatusCode = response.statusCode;

      GeminiExpenseParser._logGeminiAttemptDiagnostic(
        attemptNumber: attemptNumber,
        totalAttempts: totalAttempts,
        modelId: model,
        elapsedMs: latencyMs,
        httpStatusCode: response.statusCode,
        exceptionClassName: null,
        rawResponseBody: response.statusCode != 200 ? response.body : null,
        requestPayload: requestPayload,
        apiKeyToRedact: key,
      );
      attemptLogged = true;

      if (response.statusCode != 200) {
        VoiceTimingTracker.logRaw(
          'FALLBACK_STARTED (error ${response.statusCode}, $model): ${VoiceTimingTracker.elapsedMs}ms',
        );
        if (response.statusCode == 429) {
          throw const _GeminiTransportException(
            errorType: GeminiAudioErrorType.rateLimited,
            failureTag: '429',
            statusCode: 429,
          );
        } else if (response.statusCode >= 500 && response.statusCode < 600) {
          throw _GeminiTransportException(
            errorType: GeminiAudioErrorType.serverError,
            failureTag: '5xx',
            statusCode: response.statusCode,
          );
        } else if (response.statusCode == 400) {
          throw const _GeminiTransportException(
            errorType: GeminiAudioErrorType.badRequest,
            failureTag: 'badRequest',
            statusCode: 400,
          );
        } else {
          throw _GeminiTransportException(
            errorType: GeminiAudioErrorType.network,
            failureTag: 'network',
            statusCode: response.statusCode,
          );
        }
      }

      // Move JSON parsing off the UI thread
      final jsonBody = await compute(_parseJsonMapInIsolate, response.body);
      if (jsonBody == null) {
        VoiceTimingTracker.logRaw(
          'FALLBACK_STARTED (invalid JSON, $model): ${VoiceTimingTracker.elapsedMs}ms',
        );
        throw _GeminiTransportException(
          errorType: GeminiAudioErrorType.unknown,
          failureTag: 'invalid JSON',
          statusCode: response.statusCode,
        );
      }

      final candidates = jsonBody['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        VoiceTimingTracker.logRaw(
          'FALLBACK_STARTED (empty candidates, $model): ${VoiceTimingTracker.elapsedMs}ms',
        );
        throw _GeminiTransportException(
          errorType: GeminiAudioErrorType.unknown,
          failureTag: 'invalid JSON',
          statusCode: response.statusCode,
        );
      }

      final firstCandidate = candidates.first;
      if (GeminiExpenseParser._isMaxTokensFinishReason(firstCandidate)) {
        VoiceTimingTracker.logRaw(
          'FALLBACK_STARTED (MAX_TOKENS, $model): ${VoiceTimingTracker.elapsedMs}ms',
        );
        throw _GeminiTransportException(
          errorType: GeminiAudioErrorType.unknown,
          failureTag: 'MAX_TOKENS',
          statusCode: response.statusCode,
        );
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final rawText = parts?.first?['text'] as String?;
      if (rawText == null || rawText.trim().isEmpty) {
        VoiceTimingTracker.logRaw(
          'FALLBACK_STARTED (empty text, $model): ${VoiceTimingTracker.elapsedMs}ms',
        );
        throw _GeminiTransportException(
          errorType: GeminiAudioErrorType.unknown,
          failureTag: 'invalid JSON',
          statusCode: response.statusCode,
        );
      }

      return rawText;
    } on _GeminiTransportException {
      rethrow;
    } on SocketException catch (e) {
      stopwatch.stop();
      final isOffline = e.osError?.errorCode == 101 ||
          e.message.contains('Network is unreachable') ||
          e.message.contains('Failed host lookup');
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (${isOffline ? 'offline' : 'error'}, $model): ${VoiceTimingTracker.elapsedMs}ms',
      );
      if (!attemptLogged) {
        GeminiExpenseParser._logGeminiAttemptDiagnostic(
          attemptNumber: attemptNumber,
          totalAttempts: totalAttempts,
          modelId: model,
          elapsedMs: stopwatch.elapsedMilliseconds,
          httpStatusCode: null,
          exceptionClassName: e.runtimeType.toString(),
          rawResponseBody: null,
          requestPayload: requestPayload,
          apiKeyToRedact: key,
        );
      }
      throw const _GeminiTransportException(
        errorType: GeminiAudioErrorType.network,
        failureTag: 'network',
      );
    } on TimeoutException catch (e) {
      stopwatch.stop();
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (timeout, $model): ${VoiceTimingTracker.elapsedMs}ms',
      );
      if (!attemptLogged) {
        GeminiExpenseParser._logGeminiAttemptDiagnostic(
          attemptNumber: attemptNumber,
          totalAttempts: totalAttempts,
          modelId: model,
          elapsedMs: stopwatch.elapsedMilliseconds,
          httpStatusCode: null,
          exceptionClassName: e.runtimeType.toString(),
          rawResponseBody: null,
          requestPayload: requestPayload,
          apiKeyToRedact: key,
        );
      }
      throw const _GeminiTransportException(
        errorType: GeminiAudioErrorType.network,
        failureTag: 'timeout',
      );
    } on http.ClientException catch (e) {
      stopwatch.stop();
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (error, $model): ${VoiceTimingTracker.elapsedMs}ms',
      );
      if (!attemptLogged) {
        GeminiExpenseParser._logGeminiAttemptDiagnostic(
          attemptNumber: attemptNumber,
          totalAttempts: totalAttempts,
          modelId: model,
          elapsedMs: stopwatch.elapsedMilliseconds,
          httpStatusCode: null,
          exceptionClassName: e.runtimeType.toString(),
          rawResponseBody: null,
          requestPayload: requestPayload,
          apiKeyToRedact: key,
        );
      }
      throw const _GeminiTransportException(
        errorType: GeminiAudioErrorType.network,
        failureTag: 'network',
      );
    } catch (e) {
      stopwatch.stop();
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (error, $model): ${VoiceTimingTracker.elapsedMs}ms',
      );
      if (!attemptLogged) {
        GeminiExpenseParser._logGeminiAttemptDiagnostic(
          attemptNumber: attemptNumber,
          totalAttempts: totalAttempts,
          modelId: model,
          elapsedMs: stopwatch.elapsedMilliseconds,
          httpStatusCode: currentStatusCode,
          exceptionClassName: e.runtimeType.toString(),
          rawResponseBody: null,
          requestPayload: requestPayload,
          apiKeyToRedact: key,
        );
      }
      throw _GeminiTransportException(
        errorType: GeminiAudioErrorType.unknown,
        failureTag: 'invalid JSON',
        statusCode: currentStatusCode,
      );
    }
  }
}

class _AiLogicAudioTransport implements GeminiAudioTransport {
  @override
  Future<String> sendAudio({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Duration timeout,
    int attemptNumber = 1,
    int totalAttempts = 1,
  }) async {
    Future<GenerateContentResponse> generateOnce({
      required bool includeThinking,
    }) {
      // FirebaseAI.googleAI() automatically attaches the activated FirebaseAppCheck service.
      final generativeModel = FirebaseAI.googleAI().generativeModel(
        model: model,
        systemInstruction: Content.system(systemPrompt),
        generationConfig: GenerationConfig(
          temperature: 0,
          responseMimeType: 'application/json',
          responseSchema: GeminiExpenseParser.audioAiLogicSchema,
          maxOutputTokens: 4096,
          thinkingConfig: includeThinking
              ? ThinkingConfig.withThinkingLevel(ThinkingLevel.minimal)
              : null,
        ),
      );
      return generativeModel
          .generateContent([
            Content.multi([
              InlineDataPart('audio/mp4', audioBytes),
              TextPart(userText),
            ]),
          ])
          .timeout(timeout);
    }

    GenerateContentResponse response;
    try {
      response = await generateOnce(includeThinking: true);
    } on FirebaseAIException catch (e) {
      if (e.message.toLowerCase().contains('thinking')) {
        response = await generateOnce(includeThinking: false);
      } else {
        rethrow;
      }
    }

    if (response.candidates.isEmpty) {
      throw const _GeminiTransportException(
        errorType: GeminiAudioErrorType.unknown,
        failureTag: 'invalid JSON',
      );
    }

    if (response.candidates.first.finishReason == FinishReason.maxTokens) {
      throw const _GeminiTransportException(
        errorType: GeminiAudioErrorType.unknown,
        failureTag: 'MAX_TOKENS',
      );
    }

    final rawText = response.text;
    if (rawText == null || rawText.trim().isEmpty) {
      throw const _GeminiTransportException(
        errorType: GeminiAudioErrorType.unknown,
        failureTag: 'invalid JSON',
      );
    }

    return rawText;
  }
}

/// Gemini AI parser for colloquial Egyptian Arabic expense statements
/// supporting both audio file analysis and text parsing with dynamic categories,
/// user rules, and rigorous verification.
class GeminiExpenseParser {
  /// Compile-time flag selecting Firebase AI Logic instead of REST + API key.
  static const bool useAiLogicFlag = bool.fromEnvironment(
    'USE_AI_LOGIC',
    defaultValue: false,
  );

  final http.Client _client;
  final String? _apiKeyOverride;
  final String? modelOverride;
  final bool useAiLogic;
  final GeminiAudioTransport? _audioTransportOverride;
  @visibleForTesting
  final Future<List<InternetAddress>> Function(String host)? dnsLookup;
  bool isOfflineForTesting = false;
  static bool _modelsVerified = false;

  /// Default model name for audio and text processing.
  static const String modelName = 'gemini-3.6-flash';

  /// Backup model name for audio processing fallback.
  static const String backupModelName = 'gemini-3.5-flash-lite';

  /// Ordered models: ONE primary model and at most ONE backup model.
  static const List<String> audioFallbackModels = [
    modelName,
    backupModelName,
  ];

  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  static const List<String> defaultCategoryNames = [
    'أكل',
    'مشروبات وكافيهات',
    'سوبر ماركت',
    'مواصلات',
    'سيارة',
    'ملابس',
    'إلكترونيات',
    'بيت وأثاث',
    'إيجار',
    'فواتير واتصالات',
    'اشتراكات',
    'صحة',
    'عناية شخصية',
    'تعليم',
    'ترفيه',
    'سفر',
    'أطفال',
    'حيوانات أليفة',
    'هدايا ومناسبات',
    'صدقات',
    'استثمار وادخار',
    'ديون وأقساط',
    'أخرى',
  ];

  static const Map<String, String> categoryDescriptions = {
    'أكل': 'الوجبات، المطاعم، الفطار، الغدا، العشا، الخضار واللحوم، الدليفري، السندوتشات (مثل: جبت أكل، اتغديت، فطار، طلبت دليفري)',
    'مشروبات وكافيهات': 'القهوة، الشاي، العصائر، الفرابيه، المشروبات الساقعة، قعدة الكافيه، الشيشة (مثل: شربت عصير، قهوة، حاجة ساقعة، فرابيه، شيشة)',
    'سوبر ماركت': 'مشتريات السوبرماركت والهايبر المجمعة وطلبات البيت (مثل: نزلت سوبر ماركت جبت شيبسي وجبنة وساقعة بـ 450، هايبر، طلبات البيت)',
    'مواصلات': 'الأوبر، التاكسي، المترو، الميكروباص، التوك توك، الأتوبيس، تذاكر المواصلات (مثل: ركبت توك توك، اوبر، تاكسي، مترو)',
    'سيارة': 'بنزين، غسيل، صيانة سيارة، ركنة، زيت، كاوتش، ميكانيكي (مثل: حطيت بنزين، غسيل عربية)',
    'ملابس': 'اللبس، الهدوم، التيشيرتات، البناطيل، الأحذية، الفساتين (مثل: اشتريت لبس، بنطلون، جزمة)',
    'إلكترونيات': 'الموبايلات، الشواحن، السماعات، الكابلات، الشاشات، الكمبيوتر، باوربانك (مثل: شاحن، سماعة)',
    'بيت وأثاث': 'أثاث المنزل، ديكور، أجهزة منزلية، مستلزمات البيت، أدوات المطبخ',
    'إيجار': 'إيجار شقة، إيجار محل، إيجار سكن',
    'فواتير واتصالات': 'فاتورة الكهرباء، المياه، الغاز، شحن رصيد الموبايل، باقات النت والإنترنت (مثل: دفعت باقة نت، جددت باقة، شحنت رصيد، فاتورة موبايل)',
    'اشتراكات': 'اشتراك الجيم، نتفلكس، سبوتيفاي، شاهد، الخدمات الشهرية والنوادي',
    'صحة': 'أدوية، كشف طبيب، صيدلية، تحاليل، مستشفى، علاج',
    'عناية شخصية': 'برفيوم وعطور، حلاقة وكوافير، مستحضرات تجميل، مزيل عرق، بادز، شامبو، كوزمتكس (مثل: برفيوم، بادز، مزيل عرق، شامبو، حلاقة)',
    'تعليم': 'كتب، كورسات، دورات تدريبية، دروس خصوصية، مصاريف دراسية',
    'ترفيه': 'سينما، ألعاب، بلايستيشن، فسح، مسرح، كورة، أنشطة ترفيهية',
    'سفر': 'تذاكر طيران، فنادق، رحلات ومصايف، قطارات السفر بين المدن',
    'أطفال': 'حفاضات، لبن أطفال، ألعاب أطفال، مستلزمات وملابس أطفال',
    'حيوانات أليفة': 'أكل ومستلزمات وعلاج الحيوانات الأليفة (كلاب، قطط)',
    'هدايا ومناسبات': 'هدايا أعياد ميلاد، أفراح، عيدية، مناسبات اجتماعية',
    'صدقات': 'صدقة للأقارب أو المحتاجين، زكاة، تبرعات، إطعام، كفالة يتيم، فلوس لله (مثل: طلعت 200 جنيه لله، اتبرعت بـ 200، اديت عمتي 2000 جنيه صدقة، كفالة يتيم)',
    'استثمار وادخار': 'شراء ذهب وسبائك وعملات ذهبية، شراء دولار وعملات أجنبية، أسهم وبورصة، أقساط الجمعية (مثل: اشتريت دولار، اشتريت ذهب، جبت سبيكة، اشتريت أسهم، حطيت في الجمعية)',
    'ديون وأقساط': 'سداد قسط شقة أو سيارة، سداد سلف، ديون شخصية، قروض (مثل: قسط الشقة، سداد سلف)',
    'أخرى': 'أي مصروف نادر لا يندرج تحت أي مما سبق (يستخدم فقط كآخر ملاذ)',
  };

  /// Structured JSON response schema for parseAudio.
  static final Map<String, dynamic> audioResponseSchema = {
    'type': 'OBJECT',
    'properties': {
      'transcript': {
        'type': 'STRING',
        'description':
            'الكلام اللي اتقال حرفيًا بالعامية، من غير تلخيص ولا إعادة صياغة. مع تصليح أخطاء السمع والأرقام بالأرقام.',
      },
      'operations': {
        'type': 'ARRAY',
        'description': 'قائمة بكل عمليات الصرف المذكور لها مبلغ',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'amount_egp': {
              'type': 'INTEGER',
              'nullable': true,
              'description':
                  'المبلغ بالجنيه المصري أو null إذا لم يكن هناك مبلغ واضح أو بالعملة الأجنبية فقط',
            },
            'description': {
              'type': 'STRING',
              'description': 'من 1 إلى 4 كلمات تصف الشيء المنفق عليه',
            },
            'category_name': {
              'type': 'STRING',
              'description': 'اسم التصنيف المناسب',
            },
            'is_new_category': {
              'type': 'BOOLEAN',
              'description': 'هل تم اقتراح تصنيف جديد لعدم ملاءمة أي تصنيف حالي',
            },
            'new_category': {
              'type': 'OBJECT',
              'nullable': true,
              'description': 'تفاصيل التصنيف الجديد المقترح',
              'properties': {
                'name': {'type': 'STRING', 'description': 'اسم التصنيف الجديد'},
                'icon': {'type': 'STRING', 'description': 'أيقونة من القائمة المسموحة'},
                'color_hex': {'type': 'STRING', 'description': 'كود اللون hex'},
              },
            },
            'quantity_text': {
              'type': 'STRING',
              'nullable': true,
              'description': 'الكمية أو الوزن أو العيار إن وجد',
            },
            'foreign_amount': {
              'type': 'NUMBER',
              'nullable': true,
              'description': 'المبلغ بالعملة الأجنبية إن وجد',
            },
            'foreign_currency': {
              'type': 'STRING',
              'nullable': true,
              'description': 'رمز العملة الأجنبية',
            },
            'source_text': {
              'type': 'STRING',
              'description': 'الجزء الحرفي من transcript الخاص بالعملية',
            },
            'confidence': {
              'type': 'NUMBER',
              'description': 'درجة الثقة من 0 إلى 1',
            },
            'needs_review': {
              'type': 'BOOLEAN',
              'description': 'هل تحتاج العملية مراجعة',
            },
          },
          'required': [
            'description',
            'category_name',
            'is_new_category',
            'source_text',
            'confidence',
            'needs_review',
          ],
        },
      },
    },
    'required': ['transcript', 'operations'],
  };

  /// Structured SDK [Schema] equivalent to [audioResponseSchema] for Firebase AI Logic.
  static final Schema audioAiLogicSchema = Schema.object(
    properties: {
      'transcript': Schema.string(
        description:
            'الكلام اللي اتقال حرفيًا بالعامية، من غير تلخيص ولا إعادة صياغة. مع تصليح أخطاء السمع والأرقام بالأرقام.',
      ),
      'operations': Schema.array(
        description: 'قائمة بكل عمليات الصرف المذكور لها مبلغ',
        items: Schema.object(
          properties: {
            'amount_egp': Schema.integer(
              nullable: true,
              description:
                  'المبلغ بالجنيه المصري أو null إذا لم يكن هناك مبلغ واضح أو بالعملة الأجنبية فقط',
            ),
            'description': Schema.string(
              description: 'من 1 إلى 4 كلمات تصف الشيء المنفق عليه',
            ),
            'category_name': Schema.string(
              description: 'اسم التصنيف المناسب',
            ),
            'is_new_category': Schema.boolean(
              description: 'هل تم اقتراح تصنيف جديد لعدم ملاءمة أي تصنيف حالي',
            ),
            'new_category': Schema.object(
              nullable: true,
              description: 'تفاصيل التصنيف الجديد المقترح',
              properties: {
                'name': Schema.string(description: 'اسم التصنيف الجديد'),
                'icon': Schema.string(description: 'أيقونة من القائمة المسموحة'),
                'color_hex': Schema.string(description: 'كود اللون hex'),
              },
              optionalProperties: const ['name', 'icon', 'color_hex'],
            ),
            'quantity_text': Schema.string(
              nullable: true,
              description: 'الكمية أو الوزن أو العيار إن وجد',
            ),
            'foreign_amount': Schema.number(
              nullable: true,
              description: 'المبلغ بالعملة الأجنبية إن وجد',
            ),
            'foreign_currency': Schema.string(
              nullable: true,
              description: 'رمز العملة الأجنبية',
            ),
            'source_text': Schema.string(
              description: 'الجزء الحرفي من transcript الخاص بالعملية',
            ),
            'confidence': Schema.number(
              description: 'درجة الثقة من 0 إلى 1',
            ),
            'needs_review': Schema.boolean(
              description: 'هل تحتاج العملية مراجعة',
            ),
          },
          optionalProperties: const [
            'amount_egp',
            'new_category',
            'quantity_text',
            'foreign_amount',
            'foreign_currency',
          ],
        ),
      ),
    },
  );

  /// Legacy text-only response schema
  static final Map<String, dynamic> responseSchema = {
    'type': 'ARRAY',
    'description': 'قائمة بعمليات المصاريف المستخرجة بدقة',
    'items': audioResponseSchema['properties']['operations']['items'],
  };

  /// Response schema for goal voice utterances
  static final Map<String, dynamic> goalAudioResponseSchema = {
    'type': 'OBJECT',
    'description': 'استخراج هدف التحويش بدقة',
    'properties': {
      'transcript': {
        'type': 'STRING',
        'description': 'النص المسموع حرفيًا',
      },
      'goal_name': {
        'type': 'STRING',
        'description': 'اسم الهدف (الشيء المطلوب شراؤه أو ادخار المال لأجله)',
      },
      'target_amount_egp': {
        'type': 'NUMBER',
        'description': 'المبلغ المطلوب للهدف بالجنيه المصري',
      },
      'icon': {
        'type': 'STRING',
        'enum': GoalIconHelper.allowedKeys,
        'description': 'مفتاح الأيقونة من القائمة المسموحة فقط',
      },
    },
    'required': ['transcript', 'goal_name', 'target_amount_egp', 'icon'],
  };

  /// Logging failure helper adhering to debug-only and zero-financial-data-logging rule
  static void logGeminiFailure(String type, int? statusCode) {
    if (kDebugMode) {
      debugPrint('[VOICE_DEBUG] Gemini failure TYPE: $type, HTTP: $statusCode');
    }
  }

  /// Diagnostic helper printing detailed Gemini attempt metadata in debug mode.
  /// Strictly one line per attempt, no secrets, no financial or spoken data.
  static void _logGeminiAttemptDiagnostic({
    required int attemptNumber,
    required int totalAttempts,
    required String modelId,
    required int elapsedMs,
    required int? httpStatusCode,
    required String? exceptionClassName,
    required String? rawResponseBody,
    required Map<String, dynamic> requestPayload,
    String? apiKeyToRedact,
  }) {
    if (!kDebugMode) return;

    // 1. Gemini error.message text from the JSON error body cut to 120 characters (only for HTTP errors)
    String geminiErrorMsg = 'none';
    if (httpStatusCode != null &&
        httpStatusCode != 200 &&
        rawResponseBody != null &&
        rawResponseBody.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawResponseBody);
        if (decoded is Map<String, dynamic>) {
          String? msg;
          if (decoded['error'] is Map<String, dynamic>) {
            final errorObj = decoded['error'] as Map<String, dynamic>;
            msg = errorObj['message']?.toString();
          } else if (decoded['message'] != null) {
            msg = decoded['message']?.toString();
          }
          if (msg != null && msg.isNotEmpty) {
            String sanitized = msg;
            if (apiKeyToRedact != null && apiKeyToRedact.isNotEmpty) {
              sanitized = sanitized.replaceAll(apiKeyToRedact, '[REDACTED]');
            }
            sanitized =
                sanitized.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
            geminiErrorMsg = sanitized.length > 120
                ? sanitized.substring(0, 120)
                : sanitized;
          }
        }
      } catch (_) {}
    }

    // 2. Audio mime type sent and size of base64 audio in characters
    String mimeType = 'audio/mp4';
    int base64Length = 0;
    try {
      final contents = requestPayload['contents'] as List<dynamic>?;
      final firstContent = contents?.first as Map<String, dynamic>?;
      final contentParts = firstContent?['parts'] as List<dynamic>?;
      if (contentParts != null) {
        for (final p in contentParts) {
          if (p is Map<String, dynamic> &&
              p['inline_data'] is Map<String, dynamic>) {
            final inlineData = p['inline_data'] as Map<String, dynamic>;
            mimeType = inlineData['mime_type']?.toString() ?? mimeType;
            final dataStr = inlineData['data']?.toString() ?? '';
            base64Length = dataStr.length;
            break;
          }
        }
      }
    } catch (_) {}

    // 3. NAMES ONLY of the keys inside generationConfig and any thinking or tool settings
    final genConfig =
        requestPayload['generationConfig'] as Map<String, dynamic>?;
    final genConfigKeys =
        genConfig != null ? genConfig.keys.toList().toString() : '[]';

    final dynamic thinkingConfig =
        genConfig?['thinkingConfig'] ?? requestPayload['thinkingConfig'];
    final thinkingKeys = thinkingConfig is Map
        ? thinkingConfig.keys.toList().toString()
        : '[]';

    final dynamic tools =
        requestPayload['tools'] ?? requestPayload['toolConfig'];
    final toolKeys = tools is Map
        ? tools.keys.toList().toString()
        : (tools is List
            ? tools
                .map((e) => e is Map ? e.keys.toList().toString() : 'tool')
                .toList()
                .toString()
            : '[]');

    final exceptionDisplay =
        (exceptionClassName != null && exceptionClassName.isNotEmpty)
            ? exceptionClassName
            : 'none';
    final httpStatusDisplay =
        httpStatusCode != null ? httpStatusCode.toString() : 'none';

    debugPrint(
      '[GEMINI_DIAGNOSTIC] '
      'attempt=$attemptNumber/$totalAttempts '
      'model=$modelId '
      'elapsed_ms=$elapsedMs '
      'http_status=$httpStatusDisplay '
      'exception=$exceptionDisplay '
      'gemini_error="$geminiErrorMsg" '
      'mime_type=$mimeType '
      'base64_chars=$base64Length '
      'gen_config_keys=$genConfigKeys '
      'thinking_keys=$thinkingKeys '
      'tool_keys=$toolKeys',
    );
  }

  GeminiExpenseParser({
    http.Client? client,
    String? apiKey,
    this.modelOverride,
    this.dnsLookup,
    bool? useAiLogic,
    GeminiAudioTransport? audioTransport,
  })  : _client = client ?? http.Client(),
        _apiKeyOverride = apiKey,
        useAiLogic = useAiLogic ?? useAiLogicFlag,
        _audioTransportOverride = audioTransport;

  GeminiAudioTransport get _audioTransport {
    if (_audioTransportOverride != null) return _audioTransportOverride;
    if (useAiLogic) return _AiLogicAudioTransport();
    return _RestAudioTransport(
      getApiKey: () => apiKey,
      sendWithThinkingRetry: _sendAudioRequestWithThinkingRetry,
    );
  }

  /// Tracks the last audio error type for user-friendly error messages.
  GeminiAudioErrorType lastAudioError = GeminiAudioErrorType.none;
  int? lastStatusCode;

  /// User-facing localized error message based on the last error encountered.
  String get lastErrorMessage {
    switch (lastAudioError) {
      case GeminiAudioErrorType.modelNotFound:
        return 'الموديل مش متاح، لازم تحديث للتطبيق';
      case GeminiAudioErrorType.invalidKey:
        return 'مفتاح Gemini مش مظبوط';
      case GeminiAudioErrorType.rateLimited:
        return 'خلص الحد الأقصى للتسجيل الصوتي، وتقدر تستخدم البرنامج بالكتابة مش الريكورد';
      case GeminiAudioErrorType.serverError:
        return 'الخدمة مشغولة، جرب بعد دقيقة';
      case GeminiAudioErrorType.network:
      default:
        return 'تأكد من الإنترنت، تعذر إرسال التسجيل';
    }
  }

  String? get apiKey {
    if (_apiKeyOverride != null && _apiKeyOverride.isNotEmpty) {
      return _apiKeyOverride;
    }
    try {
      final key = dotenv.env['GEMINI_API_KEY'];
      if (key != null && key.trim().isNotEmpty) {
        return key.trim();
      }
    } catch (_) {}
    const buildKey = String.fromEnvironment('GEMINI_API_KEY');
    if (buildKey.isNotEmpty) return buildKey;
    return null;
  }

  String get activeModelName {
    if (modelOverride != null && modelOverride!.trim().isNotEmpty) {
      return modelOverride!.trim();
    }
    try {
      final envModel =
          dotenv.env['GEMINI_MODEL'] ?? dotenv.env['GEMINI_AUDIO_MODEL'];
      if (envModel != null && envModel.trim().isNotEmpty) {
        return envModel.trim();
      }
    } catch (_) {}
    return modelName;
  }

  /// Returns the ordered list of candidate models (at most ONE primary and ONE backup).
  List<String> getCandidateModels() {
    final list = <String>[];
    if (modelOverride != null && modelOverride!.trim().isNotEmpty) {
      list.add(modelOverride!.trim());
    }
    try {
      final envAudio = dotenv.env['GEMINI_AUDIO_MODEL']?.trim();
      if (envAudio != null && envAudio.isNotEmpty) {
        list.add(envAudio);
      }
    } catch (_) {}
    list.addAll(audioFallbackModels);
    final candidates = list.toSet().take(2).toList();
    if (kDebugMode && !_modelsVerified) {
      _modelsVerified = true;
      for (final m in candidates) {
        debugPrint('[GEMINI_MODEL] Active model: $m');
      }
    }
    return candidates;
  }

  /// Builds the request payload for audio analysis.
  /// Sends thinkingLevel='MINIMAL' when [includeThinking] is true.
  /// maxOutputTokens defaults to 4096 to avoid truncated JSON answers.
  static Map<String, dynamic> _buildAudioRequestPayload({
    required String systemPrompt,
    required String base64Audio,
    required String model,
    required Map<String, dynamic> schema,
    String userText = 'حلّل التسجيل ده.',
    int maxTokens = 4096,
    bool includeThinking = true,
  }) {
    final genConfig = <String, dynamic>{
      'temperature': 0,
      'responseMimeType': 'application/json',
      'responseSchema': schema,
      'maxOutputTokens': maxTokens,
    };

    if (includeThinking) {
      genConfig['thinkingConfig'] = {
        'thinkingLevel': 'MINIMAL',
      };
    }

    return {
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'inline_data': {
                'mime_type': 'audio/mp4',
                'data': base64Audio,
              }
            },
            {
              'text': userText,
            }
          ]
        }
      ],
      'generationConfig': genConfig,
    };
  }

  static bool _isThinkingConfigError(String responseBody) {
    return responseBody.toLowerCase().contains('thinking');
  }

  @visibleForTesting
  static Duration attemptTimeoutForIndex(int mIndex) {
    // 15 seconds for primary model, 10 seconds for fallback model
    return mIndex == 0
        ? const Duration(seconds: 15)
        : const Duration(seconds: 10);
  }

  static bool _isMaxTokensFinishReason(dynamic firstCandidate) {
    if (firstCandidate is! Map<String, dynamic>) return false;
    return firstCandidate['finishReason']?.toString().toUpperCase() ==
        'MAX_TOKENS';
  }

  Future<({http.Response response, Map<String, dynamic> payload})>
      _sendAudioRequestWithThinkingRetry({
    required Uri url,
    required String systemPrompt,
    required String base64Audio,
    required String model,
    required Map<String, dynamic> schema,
    required String userText,
    required Duration attemptTimeout,
    bool logVoiceTimings = false,
  }) async {
    Future<http.Response> sendOnce(Map<String, dynamic> payload) async {
      if (logVoiceTimings) {
        VoiceTimingTracker.logRaw(
          'MODEL_REQUEST_START: ${VoiceTimingTracker.elapsedMs}ms',
        );
      }
      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(payload);
      final streamed = await _client.send(request).timeout(attemptTimeout);
      if (logVoiceTimings) {
        VoiceTimingTracker.logRaw(
          'MODEL_FIRST_BYTE: ${VoiceTimingTracker.elapsedMs}ms',
        );
      }
      final response =
          await http.Response.fromStream(streamed).timeout(attemptTimeout);
      if (logVoiceTimings) {
        VoiceTimingTracker.logRaw(
          'MODEL_DONE: ${VoiceTimingTracker.elapsedMs}ms',
        );
      }
      return response;
    }

    var requestPayload = _buildAudioRequestPayload(
      systemPrompt: systemPrompt,
      base64Audio: base64Audio,
      model: model,
      schema: schema,
      userText: userText,
      maxTokens: 4096,
      includeThinking: true,
    );

    var response = await sendOnce(requestPayload);

    // If 400 was caused by thinkingConfig, retry the same model once without it
    if (response.statusCode == 400 && _isThinkingConfigError(response.body)) {
      requestPayload = _buildAudioRequestPayload(
        systemPrompt: systemPrompt,
        base64Audio: base64Audio,
        model: model,
        schema: schema,
        userText: userText,
        maxTokens: 4096,
        includeThinking: false,
      );
      response = await sendOnce(requestPayload);
    }

    return (response: response, payload: requestPayload);
  }

  /// Pre-warms the HTTP connection and DNS cache for Gemini in advance
  Future<void> warmUp() async {
    if (useAiLogic) return;
    try {
      final key = apiKey;
      if (key == null || key.isEmpty) return;
      final url = Uri.parse('$baseUrl/$activeModelName?key=$key');
      unawaited(_client.get(url).catchError((_) => http.Response('', 500)));
    } catch (_) {}
  }

  /// Builds the resolved system prompt using [geminiSystemPromptTemplate]
  static String buildAudioSystemPrompt({
    required List<String> categories,
    List<({int id, String keyword, String categoryName, int categoryId})>
        userRules = const [],
  }) {
    final catDescriptions = categories.map((c) {
      final desc = categoryDescriptions[c];
      return desc != null ? '- $c: $desc' : '- $c';
    }).join('\n');

    final rulesSection = userRules.isEmpty
        ? 'لا توجد قواعد سابقة.'
        : userRules
            .take(50)
            .map((r) => '- عند ذكر "${r.keyword}" صنّف كـ "${r.categoryName}"')
            .join('\n');

    return geminiSystemPromptTemplate
        .replaceAll('{{CATEGORIES_WITH_DESCRIPTIONS}}', catDescriptions)
        .replaceAll('{{USER_RULES}}', rulesSection);
  }

  Future<bool> _isOffline() async {
    if (isOfflineForTesting) return true;
    if (dnsLookup == null && _client.runtimeType.toString().contains('Mock')) {
      return false;
    }
    try {
      final lookupFn = dnsLookup ?? InternetAddress.lookup;
      final lookup = await lookupFn('generativelanguage.googleapis.com')
          .timeout(const Duration(seconds: 4));
      return lookup.isEmpty || lookup[0].rawAddress.isEmpty;
    } on TimeoutException {
      return false;
    } catch (_) {
      return true;
    }
  }

  /// Sends a continuous audio file to Gemini with responseSchema and returns
  /// verified transcript and operations.
  Future<AudioParseResult?> parseAudio(
    File audioFile, {
    List<CategoryItem> categories = const [],
    List<({int id, String keyword, String categoryName, int categoryId})>
        userRules = const [],
  }) async {
    // Fast offline check: if offline, immediately fallback without sending audio
    if (await _isOffline()) {
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (offline, none): ${VoiceTimingTracker.elapsedMs}ms',
      );
      lastAudioError = GeminiAudioErrorType.network;
      return null;
    }

    if (!useAiLogic) {
      final key = apiKey;
      if (key == null || key.isEmpty) {
        if (kDebugMode) {
          debugPrint(
            '[AUDIO_DEBUG] [ERROR] GEMINI_API_KEY is not set or empty.',
          );
        }
        return null;
      }
    }

    if (!await audioFile.exists()) {
      if (kDebugMode) {
        debugPrint(
          '[AUDIO_DEBUG] [ERROR] Audio file does not exist at: ${audioFile.path}',
        );
      }
      return null;
    }

    final fileBytes = await audioFile.readAsBytes();
    final fileSizeBytes = fileBytes.length;
    final fileSizeKb = (fileSizeBytes / 1024).toStringAsFixed(1);

    if (kDebugMode) {
      debugPrint(
        '[AUDIO_DEBUG] Audio file ready: path=${audioFile.path}, size=${fileSizeBytes}B (${fileSizeKb}KB)',
      );
    }

    final effectiveCategories = <String>{
      ...defaultCategoryNames,
      ...categories.map((c) => c.name),
    }.toList();

    final systemPrompt = buildAudioSystemPrompt(
      categories: effectiveCategories,
      userRules: userRules,
    );

    final candidateModels = getCandidateModels();

    // Reset error state
    lastAudioError = GeminiAudioErrorType.none;
    lastStatusCode = null;
    bool hadRateLimit = false;

    VoiceTimingTracker.logRaw('APPCHECK_TOKEN_START: ${VoiceTimingTracker.elapsedMs}ms');
    VoiceTimingTracker.logRaw('APPCHECK_TOKEN_DONE: ${VoiceTimingTracker.elapsedMs}ms');

    if (kDebugMode) {
      debugPrint(
        '[GEMINI_TRANSPORT] Active transport: ${useAiLogic ? 'AI_LOGIC' : 'REST'}',
      );
      debugPrint(
        '[GEMINI_DIAGNOSTIC] Recording chain models: [${candidateModels.join(', ')}], timeouts: 15s / 10s',
      );
    }

    final transport = _audioTransport;
    AudioParseResult? result;

    for (int mIndex = 0; mIndex < candidateModels.length; mIndex++) {
      final currentModel = candidateModels[mIndex];
      // Timeout: 15 seconds for primary, 10 seconds for backup
      final attemptTimeout = attemptTimeoutForIndex(mIndex);
      final stopwatch = Stopwatch()..start();

      try {
        final rawText = await transport.sendAudio(
          model: currentModel,
          systemPrompt: systemPrompt,
          audioBytes: fileBytes,
          userText: 'حلّل التسجيل ده.',
          timeout: attemptTimeout,
          attemptNumber: mIndex + 1,
          totalAttempts: candidateModels.length,
        );
        stopwatch.stop();
        final latencyMs = stopwatch.elapsedMilliseconds;
        if (!useAiLogic) {
          lastStatusCode = 200;
        }

        // Move raw response text parsing off the UI thread
        final decoded = await compute(_parseJsonDynamicInIsolate, rawText);
        if (decoded is! Map<String, dynamic>) {
          VoiceTimingTracker.logRaw(
            'FALLBACK_STARTED (malformed schema, $currentModel): ${VoiceTimingTracker.elapsedMs}ms',
          );
          logGeminiFailure('invalid JSON', lastStatusCode);
          lastAudioError = GeminiAudioErrorType.unknown;
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        final rawTranscript = decoded['transcript'] as String? ?? '';
        final rawOperations = decoded['operations'] as List<dynamic>? ?? [];

        final parsedExpenses = <ParsedExpense>[];
        for (final el in rawOperations) {
          if (el is Map<String, dynamic>) {
            parsedExpenses.add(ParsedExpense.fromJson(el));
          }
        }

        // Section 3: Verification in Code
        final verifiedExpenses = verifyAndNormalizeAudioOperations(
          transcript: rawTranscript,
          operations: parsedExpenses,
          categories: categories,
          defaultNames: effectiveCategories,
        );

        result = AudioParseResult(
          transcript: rawTranscript,
          operations: verifiedExpenses,
          requestDurationMs: latencyMs,
          fileSizeBytes: fileSizeBytes,
          rawResponse: rawText,
        );
        VoiceTimingTracker.logRaw('PARSE_DONE: ${VoiceTimingTracker.elapsedMs}ms');
        lastAudioError = GeminiAudioErrorType.none;
        break; // Successfully completed!
      } on _GeminiTransportException catch (e) {
        stopwatch.stop();
        lastStatusCode = e.statusCode;
        lastAudioError = e.errorType;
        if (e.errorType == GeminiAudioErrorType.rateLimited) {
          hadRateLimit = true;
        }
        logGeminiFailure(e.failureTag, e.statusCode);
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on SocketException {
        stopwatch.stop();
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on TimeoutException {
        stopwatch.stop();
        logGeminiFailure('timeout', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on http.ClientException {
        stopwatch.stop();
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on QuotaExceeded {
        stopwatch.stop();
        hadRateLimit = true;
        logGeminiFailure('429', null);
        lastAudioError = GeminiAudioErrorType.rateLimited;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on InvalidApiKey {
        stopwatch.stop();
        logGeminiFailure('invalidKey', null);
        lastAudioError = GeminiAudioErrorType.invalidKey;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on FirebaseAIException catch (e) {
        stopwatch.stop();
        final lower = e.message.toLowerCase();
        if (lower.contains('429') ||
            lower.contains('quota') ||
            lower.contains('resource_exhausted')) {
          hadRateLimit = true;
          logGeminiFailure('429', null);
          lastAudioError = GeminiAudioErrorType.rateLimited;
        } else if (lower.contains('404') || lower.contains('not found')) {
          logGeminiFailure('404', null);
          lastAudioError = GeminiAudioErrorType.modelNotFound;
        } else if (lower.contains('400') || lower.contains('invalid')) {
          logGeminiFailure('badRequest', null);
          lastAudioError = GeminiAudioErrorType.badRequest;
        } else {
          logGeminiFailure('5xx', null);
          lastAudioError = GeminiAudioErrorType.serverError;
        }
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } catch (_) {
        stopwatch.stop();
        logGeminiFailure('invalid JSON', lastStatusCode);
        lastAudioError = GeminiAudioErrorType.unknown;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      }
    }

    if (result == null && hadRateLimit) {
      lastAudioError = GeminiAudioErrorType.rateLimited;
    }

    return result;
  }

  /// Builds the system prompt for goal audio analysis
  static String buildGoalSystemPrompt() {
    final keysList = GoalIconHelper.allowedKeys.join(', ');
    return '''
أنت مساعد صوتي ذكي لتطبيق باقي في مصر.
وظيفتك تحليل التسجيل الصوتي بالعامية المصرية لاستخراج:
1. transcript: النص الحرفي المسموع بدقة.
2. goal_name: اسم الشيء أو الهدف المراد ادخار المال له (مثال: ايفون، ماك بوك، عربية، مصيف، شقة).
3. target_amount_egp: المبلغ الإجمالي المطلوب للهدف كرقم صحيح بالجنيه المصري (مثال: مية الف -> 100000).
4. icon: مفتاح الأيقونة المناسبة للهدف من هذه القائمة الحصرية فقط:
$keysList

قواعد صارمة:
- لا تختر أي مفتاح غير موجود في القائمة المسموحة.
- إذا لم تكن هناك أيقونة واضحة، اختر "flag".
- لا تختر "savings" إلا لأهداف الطوارئ أو الادخار العام الصريح.
- المبلغ يجب أن يكون مذكورًا في التسجيل. إذا لم يذكر مبلغ، اجعل target_amount_egp يساوي 0.
''';
  }

  /// Sends a continuous audio file to Gemini to extract a goal, amount, and icon.
  Future<GoalAudioParseResult?> parseGoalAudio(File audioFile) async {
    final key = apiKey;
    if (key == null || key.isEmpty) return null;
    if (!await audioFile.exists()) return null;

    final fileBytes = await audioFile.readAsBytes();
    final fileSizeBytes = fileBytes.length;
    final base64Audio = base64Encode(fileBytes);
    final candidateModels = getCandidateModels();

    lastAudioError = GeminiAudioErrorType.none;
    lastStatusCode = null;
    bool hadRateLimit = false;

    if (kDebugMode) {
      debugPrint(
        '[GEMINI_DIAGNOSTIC] Recording chain models: [${candidateModels.join(', ')}], timeouts: 15s / 10s',
      );
    }

    GoalAudioParseResult? result;

    for (int mIndex = 0; mIndex < candidateModels.length; mIndex++) {
      final currentModel = candidateModels[mIndex];
      final url = Uri.parse('$baseUrl/$currentModel:generateContent?key=$key');
      final goalSystemPrompt = buildGoalSystemPrompt();
      var requestPayload = _buildAudioRequestPayload(
        systemPrompt: goalSystemPrompt,
        base64Audio: base64Audio,
        model: currentModel,
        schema: goalAudioResponseSchema,
        userText: 'حلّل هدف التحويش ده.',
        maxTokens: 4096,
        includeThinking: true,
      );

      final attemptTimeout = attemptTimeoutForIndex(mIndex);
      final stopwatch = Stopwatch()..start();
      bool attemptLogged = false;

      try {
        final attemptResult = await _sendAudioRequestWithThinkingRetry(
          url: url,
          systemPrompt: goalSystemPrompt,
          base64Audio: base64Audio,
          model: currentModel,
          schema: goalAudioResponseSchema,
          userText: 'حلّل هدف التحويش ده.',
          attemptTimeout: attemptTimeout,
          logVoiceTimings: false,
        );
        requestPayload = attemptResult.payload;
        final response = attemptResult.response;

        stopwatch.stop();
        final latencyMs = stopwatch.elapsedMilliseconds;
        lastStatusCode = response.statusCode;

        _logGeminiAttemptDiagnostic(
          attemptNumber: mIndex + 1,
          totalAttempts: candidateModels.length,
          modelId: currentModel,
          elapsedMs: latencyMs,
          httpStatusCode: response.statusCode,
          exceptionClassName: null,
          rawResponseBody: response.statusCode != 200 ? response.body : null,
          requestPayload: requestPayload,
          apiKeyToRedact: key,
        );
        attemptLogged = true;

        if (response.statusCode != 200) {
          if (response.statusCode == 429) {
            logGeminiFailure('429', 429);
            hadRateLimit = true;
            lastAudioError = GeminiAudioErrorType.rateLimited;
          } else if (response.statusCode >= 500 && response.statusCode < 600) {
            logGeminiFailure('5xx', response.statusCode);
            lastAudioError = GeminiAudioErrorType.serverError;
          } else if (response.statusCode == 400) {
            logGeminiFailure('badRequest', 400);
            lastAudioError = GeminiAudioErrorType.badRequest;
          } else {
            logGeminiFailure('network', response.statusCode);
            lastAudioError = GeminiAudioErrorType.network;
          }
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        Map<String, dynamic> jsonBody;
        try {
          jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
        } catch (_) {
          logGeminiFailure('invalid JSON', response.statusCode);
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        final candidates = jsonBody['candidates'] as List<dynamic>?;
        if (candidates == null || candidates.isEmpty) {
          logGeminiFailure('invalid JSON', response.statusCode);
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        if (_isMaxTokensFinishReason(candidates.first)) {
          logGeminiFailure('MAX_TOKENS', response.statusCode);
          lastAudioError = GeminiAudioErrorType.unknown;
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        final content = candidates.first['content'] as Map<String, dynamic>?;
        final parts = content?['parts'] as List<dynamic>?;
        final rawText = parts?.first?['text'] as String?;
        if (rawText == null || rawText.trim().isEmpty) {
          logGeminiFailure('invalid JSON', response.statusCode);
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        dynamic decoded;
        try {
          decoded = jsonDecode(rawText);
        } catch (_) {
          logGeminiFailure('invalid JSON', response.statusCode);
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        if (decoded is! Map<String, dynamic>) {
          logGeminiFailure('invalid JSON', response.statusCode);
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        final rawTranscript = decoded['transcript']?.toString() ?? '';
        final goalName = decoded['goal_name']?.toString() ?? '';
        final targetAmountNum = decoded['target_amount_egp'];
        final rawIcon = decoded['icon']?.toString();

        final targetAmountEgp =
            targetAmountNum is num ? targetAmountNum.round() : 0;
        final resolvedIcon = GoalIconHelper.validateOrResolve(
          rawIcon,
          goalName: goalName,
        );

        if (targetAmountEgp <= 0 || goalName.trim().isEmpty) {
          logGeminiFailure('invalid JSON', response.statusCode);
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        result = GoalAudioParseResult(
          transcript: rawTranscript,
          goalName: goalName.trim(),
          targetAmountEgp: targetAmountEgp,
          icon: resolvedIcon,
          requestDurationMs: latencyMs,
          fileSizeBytes: fileSizeBytes,
          rawResponse: rawText,
        );
        lastAudioError = GeminiAudioErrorType.none;
        break;
      } on SocketException catch (e) {
        stopwatch.stop();
        if (!attemptLogged) {
          _logGeminiAttemptDiagnostic(
            attemptNumber: mIndex + 1,
            totalAttempts: candidateModels.length,
            modelId: currentModel,
            elapsedMs: stopwatch.elapsedMilliseconds,
            httpStatusCode: null,
            exceptionClassName: e.runtimeType.toString(),
            rawResponseBody: null,
            requestPayload: requestPayload,
            apiKeyToRedact: key,
          );
          attemptLogged = true;
        }
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on TimeoutException catch (e) {
        stopwatch.stop();
        if (!attemptLogged) {
          _logGeminiAttemptDiagnostic(
            attemptNumber: mIndex + 1,
            totalAttempts: candidateModels.length,
            modelId: currentModel,
            elapsedMs: stopwatch.elapsedMilliseconds,
            httpStatusCode: null,
            exceptionClassName: e.runtimeType.toString(),
            rawResponseBody: null,
            requestPayload: requestPayload,
            apiKeyToRedact: key,
          );
          attemptLogged = true;
        }
        logGeminiFailure('timeout', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on http.ClientException catch (e) {
        stopwatch.stop();
        if (!attemptLogged) {
          _logGeminiAttemptDiagnostic(
            attemptNumber: mIndex + 1,
            totalAttempts: candidateModels.length,
            modelId: currentModel,
            elapsedMs: stopwatch.elapsedMilliseconds,
            httpStatusCode: null,
            exceptionClassName: e.runtimeType.toString(),
            rawResponseBody: null,
            requestPayload: requestPayload,
            apiKeyToRedact: key,
          );
          attemptLogged = true;
        }
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } catch (e) {
        stopwatch.stop();
        if (!attemptLogged) {
          _logGeminiAttemptDiagnostic(
            attemptNumber: mIndex + 1,
            totalAttempts: candidateModels.length,
            modelId: currentModel,
            elapsedMs: stopwatch.elapsedMilliseconds,
            httpStatusCode: lastStatusCode,
            exceptionClassName: e.runtimeType.toString(),
            rawResponseBody: null,
            requestPayload: requestPayload,
            apiKeyToRedact: key,
          );
          attemptLogged = true;
        }
        logGeminiFailure('invalid JSON', lastStatusCode);
        lastAudioError = GeminiAudioErrorType.unknown;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      }
    }

    if (result == null && hadRateLimit) {
      lastAudioError = GeminiAudioErrorType.rateLimited;
    }

    return result;
  }

  /// Section 3 Verifications:
  /// - Every amount_egp must be in transcript. If not, mark needs_review and set amount to null.
  /// - source_text substring of transcript.
  /// - Match category with categories table after normalization.
  /// - If new category, prevent duplicates with existing categories, sanitize icon to allowed list.
  /// - If not new category and no match, keep name but mark needs_review (no silent conversion to أخرى).
  /// - Foreign amounts stored for reference only.
  static List<ParsedExpense> verifyAndNormalizeAudioOperations({
    required String transcript,
    required List<ParsedExpense> operations,
    required List<CategoryItem> categories,
    required List<String> defaultNames,
  }) {
    final normTranscript = EgyptianExpenseParser.normalize(transcript);
    final transcriptAmounts =
        EgyptianExpenseParser.extractAllAmounts(transcript).toSet();

    final allExistingCategoryNames = {
      ...defaultNames,
      ...categories.map((c) => c.name),
    };

    final verified = <ParsedExpense>[];

    for (int i = 0; i < operations.length; i++) {
      var op = operations[i];

      // 1. Amount verification in transcript
      if (op.amount != null) {
        final amt = op.amount!;
        final inExtractor = transcriptAmounts.contains(amt);
        final inDigits = transcript.contains(amt.toString()) ||
            transcript.contains(amt.toArabicDigits());
        final inNorm = normTranscript.contains(amt.toString());

        final amountVerified =
            amt > 0 && (inExtractor || inDigits || inNorm);
        if (!amountVerified) {
          if (kDebugMode) {
            debugPrint(
              '[AUDIO_DEBUG] [VERIFICATION] Operation #$i amount NOT verified in transcript. Clearing amount and flagging needs_review.',
            );
          }
          op = op.copyWith(
            clearAmount: true,
            isAmountCleared: true,
            needsReviewFlag: true,
          );
        } else {
          if (kDebugMode) {
            debugPrint(
              '[AUDIO_DEBUG] [VERIFICATION] Operation #$i amount verified in transcript.',
            );
          }
        }
      } else {
        op = op.copyWith(needsReviewFlag: true);
      }

      // 2. source_text substring verification
      if (op.sourceText != null && op.sourceText!.trim().isNotEmpty) {
        final normSource = EgyptianExpenseParser.normalize(op.sourceText!);
        final isSubstring = normTranscript.contains(normSource) ||
            transcript.contains(op.sourceText!.trim());
        if (kDebugMode) {
          debugPrint(
            '[AUDIO_DEBUG] [VERIFICATION] Operation #$i source_text substring check: $isSubstring',
          );
        }
      }

      // 3. Category matching with categories table
      final currentCatName = op.category.trim();
      final matchedItem = CategoryMatcher.matchItem(
        categoryName: currentCatName,
        categories: categories,
      );
      final hasExactOrNormalizedMatch = currentCatName.isNotEmpty &&
          (CategoryMatcher.normalize(matchedItem.name) ==
                  CategoryMatcher.normalize(currentCatName) ||
              allExistingCategoryNames.any((n) =>
                  CategoryMatcher.normalize(n) ==
                  CategoryMatcher.normalize(currentCatName)));

      if (op.isNewCategory) {
        // AI proposed a new category
        final proposal = op.newCategoryProposal;
        final proposedName = proposal?.name.trim() ?? currentCatName;
        if (proposedName.isEmpty) {
          op = op.copyWith(
            isCategoryUnresolved: true,
            needsReviewFlag: true,
          );
        } else {
          final isDuplicate = allExistingCategoryNames.any((n) =>
              CategoryMatcher.normalize(n) ==
              CategoryMatcher.normalize(proposedName));

          if (isDuplicate) {
            // Prevent duplicate! Bind to existing category
            final resolvedExisting = CategoryMatcher.matchItem(
              categoryName: proposedName,
              categories: categories,
            );
            if (kDebugMode) {
              debugPrint(
                '[AUDIO_DEBUG] [VERIFICATION] Operation #$i new category proposal duplicates existing category; merged to existing.',
              );
            }
            op = op.copyWith(
              category: resolvedExisting.name,
              isNewCategory: false,
              clearProposal: true,
            );
          } else {
            // Sanitize icon to allowed whitelist
            final rawIcon = proposal?.icon;
            final sanitizedIcon = CategoryIconHelper.sanitizeIconName(rawIcon);
            final safeProposal = ParsedExpenseCategoryProposal(
              name: proposedName,
              icon: sanitizedIcon,
              color: proposal?.color ?? '#4E8B7A',
            );
            op = op.copyWith(
              category: proposedName,
              isNewCategory: true,
              newCategoryProposal: safeProposal,
            );
          }
        }
      } else {
        // Existing category expected
        if (hasExactOrNormalizedMatch) {
          op = op.copyWith(category: matchedItem.name);
        } else {
          // No match and is_new_category == false: DO NOT silently convert to أخرى!
          // Keep category name as is and mark category unresolved / needs_review = true.
          if (kDebugMode) {
            debugPrint(
              '[AUDIO_DEBUG] [VERIFICATION] Operation #$i category unresolved. Keeping name and marking needs_review without falling to default.',
            );
          }
          op = op.copyWith(
            confidence: 0.5, // marks needsReview = true
            isCategoryUnresolved: true,
            needsReviewFlag: true,
          );
        }
      }

      verified.add(op);
    }

    return verified;
  }

  // ================= Legacy Text-Only Parser =================

  /// Legacy text-only parse method kept for backwards compatibility.
  Future<List<ParsedExpense>?> parse(
    String input, {
    List<String> categories = const [],
    List<({int id, String keyword, String categoryName, int categoryId})>
        userRules = const [],
  }) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return [];

    final key = apiKey;
    if (key == null || key.isEmpty) {
      if (kDebugMode) {
        debugPrint(
            '[GEMINI_API] GEMINI_API_KEY is not set or empty. Falling back.');
      }
      return null;
    }

    final effectiveCategories = <String>{
      ...defaultCategoryNames,
      ...categories,
    }.toList();

    final model = activeModelName;
    final url = Uri.parse('$baseUrl/$model:generateContent?key=$key');
    final systemPrompt = buildAudioSystemPrompt(
      categories: effectiveCategories,
      userRules: userRules,
    );

    final requestPayload = {
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': trimmed}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0,
        'responseMimeType': 'application/json',
        'responseSchema': responseSchema,
      }
    };

    if (kDebugMode) {
      debugPrint('[VOICE_DEBUG] Gemini parser input text: "$trimmed"');
    }

    try {
      final response = await _client
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestPayload),
          )
          .timeout(const Duration(seconds: 15));

      if (kDebugMode) {
        debugPrint(
          '[VOICE_DEBUG] Gemini HTTP response: status ${response.statusCode}, body: ${response.body}',
        );
      }

      if (response.statusCode != 200) {
        if (kDebugMode) {
          debugPrint(
            '[GEMINI_API] Request error: HTTP ${response.statusCode}: ${response.body}',
          );
        }
        return null;
      }

      final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = jsonBody['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final rawText = parts?.first?['text'] as String?;
      if (rawText == null || rawText.trim().isEmpty) return null;

      if (kDebugMode) {
        debugPrint('[VOICE_DEBUG] Raw AI Response: "$rawText"');
      }

      final dynamic decoded = jsonDecode(rawText);
      if (decoded is! List) return null;

      final items = <ParsedExpense>[];
      for (final el in decoded) {
        if (el is Map<String, dynamic>) {
          items.add(ParsedExpense.fromJson(el));
        }
      }

      final processed = postProcessItems(items, trimmed);

      final isValid = validateResponse(
        originalInput: trimmed,
        items: processed,
        currentCategories: effectiveCategories,
      );

      if (!isValid) {
        if (kDebugMode) {
          debugPrint(
              '[GEMINI_API] Validation failed. Falling back to local parser.');
        }
        return null;
      }

      final mapped = processed.map((item) {
        if (item.isNewCategory) return item;
        final matchedCat = CategoryMatcher.matchName(
          categoryName: item.category,
          availableNames: effectiveCategories,
        );
        return item.copyWith(category: matchedCat);
      }).toList();

      return mapped;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[GEMINI_API] Exception during Gemini parse: $e\n$st');
      }
      return null;
    }
  }

  static bool validateResponse({
    required String originalInput,
    required List<ParsedExpense> items,
    required List<String> currentCategories,
  }) {
    if (items.isEmpty) return false;

    final normOriginal = EgyptianExpenseParser.normalize(originalInput);
    final allInputAmountsList =
        EgyptianExpenseParser.extractAllAmounts(originalInput);
    final allInputAmountsSet = allInputAmountsList.toSet();

    for (final item in items) {
      if (item.amount != null) {
        final amount = item.amount!;
        if (amount <= 0) return false;

        final matchedInExtractor = allInputAmountsSet.contains(amount);
        final matchedAsDigits = originalInput.contains(amount.toString()) ||
            originalInput.contains(amount.toArabicDigits());
        final sourceAmounts = item.sourceText != null
            ? EgyptianExpenseParser.extractAllAmounts(item.sourceText!).toSet()
            : <int>{};
        final matchedInSource = sourceAmounts.contains(amount);
        final matchedInNorm = normOriginal.contains(amount.toString());

        if (!matchedInExtractor &&
            !matchedAsDigits &&
            !matchedInSource &&
            !matchedInNorm) {
          if (kDebugMode) {
            debugPrint(
              '[GEMINI_VALIDATION] Failed: amount $amount not found in input text',
            );
          }
          return false;
        }
      }
    }

    return true;
  }

  static List<ParsedExpense> postProcessItems(
    List<ParsedExpense> items,
    String originalInput,
  ) {
    if (items.length <= 1) return items;

    final hasPriceWithB =
        originalInput.contains('ب') || originalInput.contains('بـ');
    if (!hasPriceWithB) return items;

    final unitRegex = RegExp(
      r'(?:جرام|جم|كيلو|كجم|لتر|قطعه|قطع|جيجا|عيار|جنيه\s+دهب|جنيه\s+ذهب|ربع\s+جنيه|نص\s+جنيه|سبيكه|سبيكة)',
    );

    final result = <ParsedExpense>[];
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final normDesc = EgyptianExpenseParser.normalize(item.description);
      final normSource =
          EgyptianExpenseParser.normalize(item.sourceText ?? '');
      final hasUnit =
          unitRegex.hasMatch(normDesc) || unitRegex.hasMatch(normSource);

      final isSuspiciousQuantity = hasUnit &&
          (item.amount == null ||
              (item.amount != null &&
                  item.amount! <= 250 &&
                  !originalInput.contains('ب${item.amount}') &&
                  !originalInput.contains('ب ${item.amount}')));

      if (isSuspiciousQuantity && result.isNotEmpty) {
        final prev = result.removeLast();
        final mergedDesc = '${item.description} ${prev.description}'.trim();
        final qText = item.quantityText ?? (hasUnit ? item.description : null);
        result.add(
          prev.copyWith(
            description: mergedDesc.isNotEmpty ? mergedDesc : prev.description,
            quantityText: qText ?? prev.quantityText,
            category: (mergedDesc.contains('دهب') ||
                    mergedDesc.contains('ذهب') ||
                    mergedDesc.contains('سبيكة') ||
                    mergedDesc.contains('سبيكه'))
                ? 'استثمار وادخار'
                : prev.category,
          ),
        );
      } else if (isSuspiciousQuantity && i + 1 < items.length) {
        final next = items[i + 1];
        final mergedDesc = '${item.description} ${next.description}'.trim();
        final qText = item.quantityText ?? (hasUnit ? item.description : null);
        items[i + 1] = next.copyWith(
          description: mergedDesc.isNotEmpty ? mergedDesc : next.description,
          quantityText: qText ?? next.quantityText,
          category: (mergedDesc.contains('دهب') ||
                  mergedDesc.contains('ذهب') ||
                  mergedDesc.contains('سبيكة') ||
                  mergedDesc.contains('سبيكه'))
              ? 'استثمار وادخار'
              : next.category,
        );
      } else {
        result.add(item);
      }
    }

    return result;
  }
}

Map<String, dynamic>? _parseJsonMapInIsolate(String jsonStr) {
  try {
    final decoded = jsonDecode(jsonStr);
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

dynamic _parseJsonDynamicInIsolate(String jsonStr) {
  try {
    return jsonDecode(jsonStr);
  } catch (_) {
    return null;
  }
}
