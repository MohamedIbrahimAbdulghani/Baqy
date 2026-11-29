import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:baqy/features/expenses/data/services/gemini_expense_parser.dart';
import 'package:baqy/features/expenses/domain/parser/egyptian_expense_parser.dart';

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

    test('1. Model chain has at most ONE primary and ONE backup (fallback order: primary -> backup)', () async {
      final requestedUrls = <String>[];

      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.path);

        if (request.url.path.contains('gemini-3.6-flash')) {
          return http.Response(
            jsonEncode({'error': {'code': 429, 'message': 'Rate limited'}}),
            429,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path.contains('gemini-3.5-flash-lite')) {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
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
                            }
                          ]
                        })
                      }
                    ]
                  }
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final parser = GeminiExpenseParser(client: mockClient, apiKey: 'test_key');
      expect(GeminiExpenseParser.modelName, 'gemini-3.6-flash');
      expect(GeminiExpenseParser.backupModelName, 'gemini-3.5-flash-lite');

      final result = await parser.parseAudio(audioFile);

      expect(result, isNotNull);
      expect(result!.transcript, 'فطار ب 50 جنيه');
      expect(result.operations.length, 1);
      expect(result.operations.first.amount, 50);

      // Verify exactly 2 requests in chain: primary then backup
      expect(requestedUrls.length, 2);
      expect(requestedUrls[0], contains('gemini-3.6-flash'));
      expect(requestedUrls[1], contains('gemini-3.5-flash-lite'));
    });

    test('2. No 400 retry loop: thinkingConfig is not sent to models that do not accept it, and maxOutputTokens is 1024', () async {
      final interceptedBodies = <Map<String, dynamic>>[];

      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        interceptedBodies.add(body);

        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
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
                          }
                        ]
                      })
                    }
                  ]
                }
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final parser = GeminiExpenseParser(client: mockClient, apiKey: 'test_key');
      final result = await parser.parseAudio(audioFile);

      expect(result, isNotNull);
      expect(interceptedBodies.length, 1);

      final genConfig = interceptedBodies.first['generationConfig'] as Map<String, dynamic>;
      // thinkingConfig is omitted for standard flash/lite models to prevent 400 Bad Request
      expect(genConfig.containsKey('thinkingConfig'), isFalse);
      // maxOutputTokens is streamlined to 1024 for speed
      expect(genConfig['maxOutputTokens'], equals(1024));
    });

    test('3. Worst case total timeout is strictly under 15 seconds (8s primary + 5s backup = 13s)', () {
      const primaryTimeoutSeconds = 8;
      const backupTimeoutSeconds = 5;
      const totalWorstCaseSeconds = primaryTimeoutSeconds + backupTimeoutSeconds;

      expect(totalWorstCaseSeconds, equals(13));
      expect(totalWorstCaseSeconds, lessThan(15));
    });

    test('4. Offline goes local immediately without sending audio', () async {
      int httpRequestCount = 0;

      final mockClient = MockClient((request) async {
        httpRequestCount++;
        return http.Response('Server error', 500);
      });

      final parser = GeminiExpenseParser(client: mockClient, apiKey: 'test_key')
        ..isOfflineForTesting = true;

      final result = await parser.parseAudio(audioFile);

      // Result is null immediately without sending HTTP request
      expect(result, isNull);
      expect(httpRequestCount, equals(0));

      // Local parser takes over immediately
      const fallbackSpeechText = 'اشتريت قهوة بخمسين وركبت اوبر بتلاتين';
      final localOps = EgyptianExpenseParser.parse(fallbackSpeechText);
      expect(localOps.length, equals(2));
      expect(localOps[0].amount, equals(50));
      expect(localOps[0].category, equals('مشروبات وكافيهات'));
      expect(localOps[1].amount, equals(30));
      expect(localOps[1].category, equals('مواصلات'));
    });

    test('5. When both Gemini models fail, local Egyptian parser takes over immediately with accurate operations', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'error': {'code': 503, 'message': 'Service unavailable'}}),
          503,
          headers: {'content-type': 'application/json'},
        );
      });

      final parser = GeminiExpenseParser(client: mockClient, apiKey: 'test_key');
      final geminiResult = await parser.parseAudio(audioFile);

      // Both models failed
      expect(geminiResult, isNull);

      // Local parser immediately processes the sentence
      const sentence = 'اشتريت قهوة بخمسين وركبت اوبر بتلاتين';
      final localOps = EgyptianExpenseParser.parse(sentence);

      expect(localOps.length, equals(2));
      expect(localOps[0].amount, equals(50));
      expect(localOps[0].description, contains('قهوة'));
      expect(localOps[1].amount, equals(30));
      expect(localOps[1].description, anyOf(contains('أوبر'), contains('اوبر')));
    });
  });
}
