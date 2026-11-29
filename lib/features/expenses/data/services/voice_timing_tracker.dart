import 'package:flutter/foundation.dart';

/// Temporary debug timing tracker for measuring voice recording analysis pipeline.
/// Prints ONLY event names and elapsed milliseconds without any audio, text, amounts,
/// ids, emails, or tokens.
class VoiceTimingTracker {
  static Stopwatch? _stopwatch;

  static void reset() {
    _stopwatch = Stopwatch()..start();
  }

  static int get elapsedMs => _stopwatch?.elapsedMilliseconds ?? 0;

  static void log(String event) {
    if (kDebugMode && _stopwatch != null) {
      debugPrint('[VOICE_TIMING] $event: ${elapsedMs}ms');
    }
  }

  static void logRaw(String message) {
    if (kDebugMode) {
      debugPrint('[VOICE_TIMING] $message');
    }
  }
}
