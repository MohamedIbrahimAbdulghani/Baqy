import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' show ClientException;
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
  timeout, // request timeout
  network, // Socket, ClientException, offline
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
    required Schema responseSchema,
    required Duration timeout,
    bool includeThinking = true,
  });
}

class _GeminiTransportException implements Exception {
  final GeminiAudioErrorType errorType;
  final String failureTag;

  const _GeminiTransportException({
    required this.errorType,
    required this.failureTag,
  });
}

class _AiLogicAudioTransport implements GeminiAudioTransport {
  @override
  Future<String> sendAudio({
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Schema responseSchema,
    required Duration timeout,
    bool includeThinking = true,
  }) async {
    // FirebaseAI.googleAI() automatically attaches the activated FirebaseAppCheck service.
    final generativeModel = FirebaseAI.googleAI().generativeModel(
      model: model,
      systemInstruction: Content.system(systemPrompt),
      generationConfig: GenerationConfig(
        temperature: 0,
        responseMimeType: 'application/json',
        responseSchema: responseSchema,
        maxOutputTokens: 4096,
        thinkingConfig: GeminiExpenseParser.thinkingConfigForModel(
          model,
          includeThinking: includeThinking,
        ),
      ),
    );
    final response = await generativeModel
        .generateContent([
          Content.multi([
            InlineDataPart('audio/mp4', audioBytes),
            TextPart(userText),
          ]),
        ])
        .timeout(timeout);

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

/// Gemini AI parser for colloquial Egyptian Arabic expense and goal statements
/// via Firebase AI Logic with dynamic categories, user rules, and verification.
class GeminiExpenseParser {
  final String? modelOverride;
  final GeminiAudioTransport? _audioTransportOverride;
  @visibleForTesting
  final Future<List<InternetAddress>> Function(String host)? dnsLookup;
  bool isOfflineForTesting = false;
  static bool _modelsVerified = false;

  /// Default model name for audio processing.
  static const String modelName = 'gemini-3.6-flash';

  /// Backup model name for audio processing fallback.
  static const String backupModelName = 'gemini-3.5-flash-lite';

  /// Timeout configuration (normal vs >45s audio).
  static const Duration primaryTimeout = Duration(seconds: 25);
  static const Duration backupTimeout = Duration(seconds: 20);
  static const Duration longAudioPrimaryTimeout = Duration(seconds: 40);
  static const Duration longAudioBackupTimeout = Duration(seconds: 30);
  static const int longAudioThresholdSeconds = 45;

  /// Ordered models: ONE primary model and at most ONE backup model.
  static const List<String> audioFallbackModels = [
    modelName,
    backupModelName,
  ];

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

  /// Structured JSON response schema for REST parseAudio.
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
            'kind': {
              'type': 'STRING',
              'enum': [
                'expense',
                'income',
                'gamaeya_installment',
                'debt',
                'goal',
                'subscription',
                'expected_income',
                'other',
              ],
              'description': 'نوع العملية',
            },
            'gamaeyaName': {
              'type': 'STRING',
              'nullable': true,
              'description':
                  'اسم الجمعية المذكور في حالة gamaeya_installment فقط، أو نص فارغ لو لم يُذكر',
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

  /// Legacy text-only response schema
  static final Map<String, dynamic> responseSchema = {
    'type': 'ARRAY',
    'description': 'قائمة بعمليات المصاريف المستخرجة بدقة',
    'items': audioResponseSchema['properties']['operations']['items'],
  };

  /// Structured SDK [Schema] for [parseAudio].
  static final Schema audioAiLogicSchema = Schema.object(
    propertyOrdering: const ['transcript', 'operations'],
    properties: {
      'transcript': Schema.string(
        description:
            'الكلام اللي اتقال بالعامية المصرية بدقة وإملاء عربي سليم (مثل قهوة وليس اهواه) مع كتابة الأرقام أرقامًا إنجليزية واضحة بدون فواصل.',
      ),
      'operations': Schema.array(
        description: 'قائمة بكل عمليات الصرف المذكور لها مبلغ',
        items: Schema.object(
          propertyOrdering: const [
            'source_text',
            'amount_egp',
            'description',
            'category_name',
            'is_new_category',
            'new_category',
            'quantity_text',
            'foreign_amount',
            'foreign_currency',
            'confidence',
            'needs_review',
            'kind',
            'gamaeyaName',
          ],
          properties: {
            'amount_egp': Schema.integer(
              nullable: true,
              description:
                  'المبلغ بالجنيه المصري أو null إذا لم يكن هناك مبلغ واضح أو بالعملة الأجنبية فقط',
            ),
            'description': Schema.string(
              description:
                  'من 1 إلى 4 كلمات بإملاء عربي سليم تصف الشيء المنفق عليه (مثل قهوة وليس اهواه)',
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
            'kind': Schema.enumString(
              enumValues: const [
                'expense',
                'income',
                'gamaeya_installment',
                'debt',
                'goal',
                'subscription',
                'expected_income',
                'other',
              ],
              description: 'نوع العملية',
            ),
            'gamaeyaName': Schema.string(
              nullable: true,
              description:
                  'اسم الجمعية المذكور في حالة gamaeya_installment فقط، أو نص فارغ لو لم يُذكر',
            ),
          },
          optionalProperties: const [
            'amount_egp',
            'new_category',
            'quantity_text',
            'foreign_amount',
            'foreign_currency',
            'kind',
            'gamaeyaName',
          ],
        ),
      ),
    },
  );

  /// Structured SDK [Schema] for [parseGoalAudio].
  static final Schema goalAiLogicSchema = Schema.object(
    description: 'استخراج هدف التحويش بدقة',
    propertyOrdering: const [
      'transcript',
      'goal_name',
      'target_amount_egp',
      'icon',
    ],
    properties: {
      'transcript': Schema.string(
        description: 'النص المسموع بإملاء عربي سليم وأرقام واضحة',
      ),
      'goal_name': Schema.string(
        description: 'اسم الهدف (الشيء المطلوب شراؤه أو ادخار المال لأجله)',
      ),
      'target_amount_egp': Schema.number(
        description: 'المبلغ المطلوب للهدف بالجنيه المصري',
      ),
      'icon': Schema.enumString(
        enumValues: GoalIconHelper.allowedKeys,
        description: 'مفتاح الأيقونة من القائمة المسموحة فقط',
      ),
    },
  );

  /// Returns the model-appropriate [ThinkingConfig], or null if disabled/unknown.
  @visibleForTesting
  static ThinkingConfig? thinkingConfigForModel(
    String model, {
    bool includeThinking = true,
  }) {
    if (!includeThinking) return null;
    final normalized = model.trim().toLowerCase();
    if (normalized.startsWith('gemini-3.')) {
      return ThinkingConfig.withThinkingLevel(ThinkingLevel.minimal);
    }
    if (normalized.startsWith('gemini-2.5-')) {
      return ThinkingConfig.withThinkingBudget(0);
    }
    return null;
  }

  static void _logModelCallException(Object error) {
    if (!kDebugMode) return;
    final raw = error.toString();
    final clipped = raw.length > 200 ? raw.substring(0, 200) : raw;
    debugPrint('[VOICE_ERROR] ${error.runtimeType}: $clipped');
  }

  static GeminiAudioErrorType _classifyUnexpectedException(Object error) {
    final lower = error.toString().toLowerCase();
    if (error is ArgumentError ||
        lower.contains('400') ||
        lower.contains('invalid-argument') ||
        lower.contains('invalid_argument') ||
        lower.contains('invalid argument') ||
        lower.contains('not supported') ||
        lower.contains('unsupported') ||
        lower.contains('bad request')) {
      logGeminiFailure('bad_request', 400);
      return GeminiAudioErrorType.badRequest;
    }
    if (error is FormatException) {
      logGeminiFailure('invalid JSON', null);
      return GeminiAudioErrorType.unknown;
    }
    logGeminiFailure('unknown', null);
    return GeminiAudioErrorType.unknown;
  }

  /// Logging failure helper adhering to debug-only and zero-financial-data-logging rule.
  static void logGeminiFailure(String type, int? statusCode) {
    if (kDebugMode) {
      debugPrint('[VOICE_DEBUG] Gemini failure TYPE: $type, HTTP: $statusCode');
    }
  }

  GeminiExpenseParser({
    this.modelOverride,
    this.dnsLookup,
    GeminiAudioTransport? audioTransport,
  }) : _audioTransportOverride = audioTransport;

  GeminiAudioTransport get _audioTransport =>
      _audioTransportOverride ?? _AiLogicAudioTransport();

  /// Tracks the last audio error type for user-friendly error messages.
  GeminiAudioErrorType lastAudioError = GeminiAudioErrorType.none;

  /// User-facing localized error message based on the last error encountered.
  String get lastErrorMessage {
    switch (lastAudioError) {
      case GeminiAudioErrorType.modelNotFound:
        return 'الموديل مش متاح، لازم تحديث للتطبيق';
      case GeminiAudioErrorType.invalidKey:
        return 'مفتاح Gemini مش مظبوط';
      case GeminiAudioErrorType.rateLimited:
      case GeminiAudioErrorType.serverError:
      case GeminiAudioErrorType.timeout:
      case GeminiAudioErrorType.badRequest:
        return 'الخدمة مشغولة دلوقتي. جرّب بعد شوية، أو سجّل يدوي.';
      case GeminiAudioErrorType.network:
      default:
        return 'تأكد من الإنترنت، تعذر إرسال التسجيل';
    }
  }

  /// Returns the ordered list of candidate models (at most ONE primary and ONE backup).
  List<String> getCandidateModels() {
    final list = <String>[];
    if (modelOverride != null && modelOverride!.trim().isNotEmpty) {
      list.add(modelOverride!.trim());
    }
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

  @visibleForTesting
  static Duration attemptTimeoutForIndex(
    int mIndex, {
    int? audioDurationSeconds,
  }) {
    final isLong = (audioDurationSeconds ?? 0) > longAudioThresholdSeconds;
    if (mIndex == 0) {
      return isLong ? longAudioPrimaryTimeout : primaryTimeout;
    }
    return isLong ? longAudioBackupTimeout : backupTimeout;
  }

  static int _estimateDurationSeconds(String path, int fileSizeBytes) {
    final isWidget = path.split(Platform.pathSeparator).last.startsWith('baqy_widget_rec_');
    final bytesPerSecond = isWidget ? 4000 : 8000;
    return fileSizeBytes ~/ bytesPerSecond;
  }

  /// No-op warm-up hook kept for caller compatibility (AI Logic needs no key check).
  Future<void> warmUp() async {}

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
    if (dnsLookup == null && _audioTransportOverride != null) {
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

  GeminiAudioErrorType _mapFirebaseAiException(
    FirebaseAIException e, {
    required void Function() onRateLimit,
  }) {
    if (e is QuotaExceeded) {
      onRateLimit();
      logGeminiFailure('429', null);
      return GeminiAudioErrorType.rateLimited;
    }
    if (e is InvalidApiKey) {
      logGeminiFailure('invalidKey', null);
      return GeminiAudioErrorType.invalidKey;
    }
    final lower = e.message.toLowerCase();
    if (lower.contains('429') ||
        lower.contains('quota') ||
        lower.contains('resource_exhausted')) {
      onRateLimit();
      logGeminiFailure('429', null);
      return GeminiAudioErrorType.rateLimited;
    }
    if (lower.contains('404') || lower.contains('not found')) {
      logGeminiFailure('404', null);
      return GeminiAudioErrorType.modelNotFound;
    }
    if (lower.contains('400') ||
        lower.contains('invalid') ||
        lower.contains('invalid-argument') ||
        lower.contains('invalid_argument') ||
        lower.contains('not supported') ||
        lower.contains('unsupported')) {
      logGeminiFailure('bad_request', 400);
      return GeminiAudioErrorType.badRequest;
    }
    logGeminiFailure('5xx', null);
    return GeminiAudioErrorType.serverError;
  }

  Future<String> _sendWithThinkingRetry({
    required GeminiAudioTransport transport,
    required String model,
    required String systemPrompt,
    required Uint8List audioBytes,
    required String userText,
    required Schema responseSchema,
    required Duration timeout,
  }) async {
    try {
      return await transport.sendAudio(
        model: model,
        systemPrompt: systemPrompt,
        audioBytes: audioBytes,
        userText: userText,
        responseSchema: responseSchema,
        timeout: timeout,
        includeThinking: true,
      );
    } on FirebaseAIException catch (e) {
      if (e.message.toLowerCase().contains('thinking')) {
        return transport.sendAudio(
          model: model,
          systemPrompt: systemPrompt,
          audioBytes: audioBytes,
          userText: userText,
          responseSchema: responseSchema,
          timeout: timeout,
          includeThinking: false,
        );
      }
      rethrow;
    }
  }

  /// Sends a continuous audio file to Gemini via Firebase AI Logic and returns
  /// verified transcript and operations.
  Future<AudioParseResult?> parseAudio(
    File audioFile, {
    List<CategoryItem> categories = const [],
    List<({int id, String keyword, String categoryName, int categoryId})>
        userRules = const [],
    int? audioDurationSeconds,
  }) async {
    // Fast offline check: if offline, immediately fallback without sending audio
    if (await _isOffline()) {
      VoiceTimingTracker.logRaw(
        'FALLBACK_STARTED (offline, none): ${VoiceTimingTracker.elapsedMs}ms',
      );
      lastAudioError = GeminiAudioErrorType.network;
      return null;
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
    final effectiveDurationSeconds =
        audioDurationSeconds ?? _estimateDurationSeconds(audioFile.path, fileSizeBytes);

    // Reset error state
    lastAudioError = GeminiAudioErrorType.none;
    bool hadRateLimit = false;
    String? answeredModel;
    final totalStopwatch = Stopwatch()..start();

    if (kDebugMode) {
      final pTimeout = attemptTimeoutForIndex(0, audioDurationSeconds: effectiveDurationSeconds).inSeconds;
      final bTimeout = attemptTimeoutForIndex(1, audioDurationSeconds: effectiveDurationSeconds).inSeconds;
      debugPrint('[GEMINI_TRANSPORT] Active transport: AI_LOGIC');
      debugPrint(
        '[GEMINI_DIAGNOSTIC] Recording chain models: [${candidateModels.join(', ')}], timeouts: ${pTimeout}s / ${bTimeout}s',
      );
    }

    final transport = _audioTransport;
    AudioParseResult? result;

    for (int mIndex = 0; mIndex < candidateModels.length; mIndex++) {
      final currentModel = candidateModels[mIndex];
      final attemptTimeout = attemptTimeoutForIndex(
        mIndex,
        audioDurationSeconds: effectiveDurationSeconds,
      );
      final stopwatch = Stopwatch()..start();

      try {
        final rawText = await _sendWithThinkingRetry(
          transport: transport,
          model: currentModel,
          systemPrompt: systemPrompt,
          audioBytes: fileBytes,
          userText: 'حلّل التسجيل ده.',
          responseSchema: audioAiLogicSchema,
          timeout: attemptTimeout,
        );
        stopwatch.stop();
        final latencyMs = stopwatch.elapsedMilliseconds;

        // Move raw response text parsing off the UI thread
        final decoded = await compute(_parseJsonDynamicInIsolate, rawText);
        if (decoded is! Map<String, dynamic>) {
          VoiceTimingTracker.logRaw(
            'FALLBACK_STARTED (malformed schema, $currentModel): ${VoiceTimingTracker.elapsedMs}ms',
          );
          logGeminiFailure('invalid JSON', null);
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
        answeredModel = currentModel;
        VoiceTimingTracker.logRaw('PARSE_DONE: ${VoiceTimingTracker.elapsedMs}ms');
        lastAudioError = GeminiAudioErrorType.none;
        break; // Successfully completed!
      } on _GeminiTransportException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        lastAudioError = e.errorType;
        if (e.errorType == GeminiAudioErrorType.rateLimited) {
          hadRateLimit = true;
        }
        logGeminiFailure(e.failureTag, null);
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on SocketException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on TimeoutException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        logGeminiFailure('timeout', null);
        lastAudioError = GeminiAudioErrorType.timeout;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on ClientException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on FirebaseAIException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        lastAudioError = _mapFirebaseAiException(
          e,
          onRateLimit: () => hadRateLimit = true,
        );
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        lastAudioError = _classifyUnexpectedException(e);
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      }
    }

    if (result == null && hadRateLimit) {
      lastAudioError = GeminiAudioErrorType.rateLimited;
    }

    totalStopwatch.stop();
    if (kDebugMode) {
      debugPrint(
        '[VOICE_MODEL] model=${answeredModel ?? 'none'} elapsedMs=${totalStopwatch.elapsedMilliseconds}',
      );
    }

    return result;
  }

  /// Builds the system prompt for goal audio analysis
  static String buildGoalSystemPrompt() {
    final keysList = GoalIconHelper.allowedKeys.join(', ');
    return '''
أنت مساعد صوتي ذكي لتطبيق باقي في مصر.
وظيفتك تحليل التسجيل الصوتي بالعامية المصرية لاستخراج:
1. transcript: النص المسموع بإملاء عربي مصري سليم وأرقام إنجليزية واضحة (صحّح أخطاء السمع والنطق العامي).
2. goal_name: اسم الشيء أو الهدف المراد ادخار المال له بإملاء صحيح وواضح (مثال: ايفون، ماك بوك، عربية، مصيف، شقة).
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

  /// Sends a continuous audio file to Gemini via Firebase AI Logic to extract
  /// a goal, amount, and icon.
  Future<GoalAudioParseResult?> parseGoalAudio(
    File audioFile, {
    int? audioDurationSeconds,
  }) async {
    if (!await audioFile.exists()) return null;

    final fileBytes = await audioFile.readAsBytes();
    final fileSizeBytes = fileBytes.length;
    final candidateModels = getCandidateModels();
    final goalSystemPrompt = buildGoalSystemPrompt();
    final effectiveDurationSeconds =
        audioDurationSeconds ?? _estimateDurationSeconds(audioFile.path, fileSizeBytes);

    lastAudioError = GeminiAudioErrorType.none;
    bool hadRateLimit = false;
    String? answeredModel;
    final totalStopwatch = Stopwatch()..start();

    if (kDebugMode) {
      final pTimeout = attemptTimeoutForIndex(0, audioDurationSeconds: effectiveDurationSeconds).inSeconds;
      final bTimeout = attemptTimeoutForIndex(1, audioDurationSeconds: effectiveDurationSeconds).inSeconds;
      debugPrint(
        '[GEMINI_DIAGNOSTIC] Recording chain models: [${candidateModels.join(', ')}], timeouts: ${pTimeout}s / ${bTimeout}s',
      );
    }

    final transport = _audioTransport;
    GoalAudioParseResult? result;

    for (int mIndex = 0; mIndex < candidateModels.length; mIndex++) {
      final currentModel = candidateModels[mIndex];
      final attemptTimeout = attemptTimeoutForIndex(
        mIndex,
        audioDurationSeconds: effectiveDurationSeconds,
      );
      final stopwatch = Stopwatch()..start();

      try {
        final rawText = await _sendWithThinkingRetry(
          transport: transport,
          model: currentModel,
          systemPrompt: goalSystemPrompt,
          audioBytes: fileBytes,
          userText: 'حلّل هدف التحويش ده.',
          responseSchema: goalAiLogicSchema,
          timeout: attemptTimeout,
        );
        stopwatch.stop();
        final latencyMs = stopwatch.elapsedMilliseconds;

        dynamic decoded;
        try {
          decoded = jsonDecode(rawText);
        } catch (_) {
          logGeminiFailure('invalid JSON', null);
          lastAudioError = GeminiAudioErrorType.unknown;
          if (mIndex + 1 < candidateModels.length) continue;
          break;
        }

        if (decoded is! Map<String, dynamic>) {
          logGeminiFailure('invalid JSON', null);
          lastAudioError = GeminiAudioErrorType.unknown;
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
          logGeminiFailure('invalid JSON', null);
          lastAudioError = GeminiAudioErrorType.unknown;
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
        answeredModel = currentModel;
        lastAudioError = GeminiAudioErrorType.none;
        break;
      } on _GeminiTransportException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        lastAudioError = e.errorType;
        if (e.errorType == GeminiAudioErrorType.rateLimited) {
          hadRateLimit = true;
        }
        logGeminiFailure(e.failureTag, null);
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on SocketException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on TimeoutException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        logGeminiFailure('timeout', null);
        lastAudioError = GeminiAudioErrorType.timeout;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on ClientException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        logGeminiFailure('network', null);
        lastAudioError = GeminiAudioErrorType.network;
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } on FirebaseAIException catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        lastAudioError = _mapFirebaseAiException(
          e,
          onRateLimit: () => hadRateLimit = true,
        );
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      } catch (e) {
        stopwatch.stop();
        _logModelCallException(e);
        lastAudioError = _classifyUnexpectedException(e);
        if (mIndex + 1 < candidateModels.length) continue;
        break;
      }
    }

    if (result == null && hadRateLimit) {
      lastAudioError = GeminiAudioErrorType.rateLimited;
    }

    totalStopwatch.stop();
    if (kDebugMode) {
      debugPrint(
        '[VOICE_MODEL] model=${answeredModel ?? 'none'} elapsedMs=${totalStopwatch.elapsedMilliseconds}',
      );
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
      if (op.effectiveKind == ParsedOperationKind.gamaeyaInstallment) {
        op = op.copyWith(
          category: 'جمعيات',
          isNewCategory: false,
          clearProposal: true,
          isCategoryUnresolved: false,
        );
      } else if (op.effectiveKind == ParsedOperationKind.income) {
        final currentCatName = op.category.trim();
        final matchedItem = CategoryMatcher.matchItem(
          categoryName: currentCatName,
          categories: categories,
        );
        op = op.copyWith(
          category: matchedItem.name,
          isNewCategory: false,
          clearProposal: true,
          isCategoryUnresolved: false,
        );
      } else if (!op.effectiveKind.isSupported) {
        // Unsupported kinds (debt, goal, subscription, expected_income, other)
        // are never saved; keep them as-is.
      } else {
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
      }

      verified.add(op);
    }

    return verified;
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

dynamic _parseJsonDynamicInIsolate(String jsonStr) {
  try {
    return jsonDecode(jsonStr);
  } catch (_) {
    return null;
  }
}
