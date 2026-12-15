import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/voice_limits.dart';
import '../utils/cairo_time_helper.dart';

/// Tracks daily successful voice-parsing usage per account in Africa/Cairo time.
///
/// Never logs or prints user IDs.
class VoiceDailyLimitService {
  VoiceDailyLimitService({
    DateTime Function()? clock,
    Future<SharedPreferences> Function()? prefsProvider,
    Future<void> Function({required String cairoDate, required int count})?
        onSyncWidget,
  })  : _clock = clock ?? DateTime.now,
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
        _onSyncWidget = onSyncWidget;

  final DateTime Function() _clock;
  final Future<SharedPreferences> Function() _prefsProvider;
  final Future<void> Function({required String cairoDate, required int count})?
      _onSyncWidget;

  static const String _dateKeyPrefix = 'voice_daily_date_';
  static const String _countKeyPrefix = 'voice_daily_count_';
  static final Map<String, Object> _memoryFallback = {};

  String _todayCairo() => CairoTimeHelper.formatCairoDate(_clock());

  Future<SharedPreferences?> _safePrefs() async {
    try {
      return await _prefsProvider();
    } catch (_) {
      return null;
    }
  }

  Future<int> getUsedToday(String uid) async {
    final prefs = await _safePrefs();
    final today = _todayCairo();
    final storedDate = prefs != null
        ? prefs.getString('$_dateKeyPrefix$uid')
        : _memoryFallback['$_dateKeyPrefix$uid'] as String?;
    if (storedDate != today) {
      if (kDebugMode) {
        debugPrint(
          '[VOICE_LIMIT] event=read used=0 remaining=$dailyVoiceLimit dayKey=$today',
        );
      }
      return 0;
    }
    final used = prefs != null
        ? (prefs.getInt('$_countKeyPrefix$uid') ?? 0)
        : (_memoryFallback['$_countKeyPrefix$uid'] as int? ?? 0);
    if (kDebugMode) {
      final rem = (dailyVoiceLimit - used).clamp(0, dailyVoiceLimit);
      debugPrint(
        '[VOICE_LIMIT] event=read used=$used remaining=$rem dayKey=$today',
      );
    }
    return used;
  }

  Future<int> getRemainingToday(String uid) async {
    final used = await getUsedToday(uid);
    return (dailyVoiceLimit - used).clamp(0, dailyVoiceLimit);
  }

  Future<bool> isAtLimit(String uid) async {
    return (await getUsedToday(uid)) >= dailyVoiceLimit;
  }

  Future<int> incrementUsedToday(String uid) async {
    final prefs = await _safePrefs();
    final today = _todayCairo();
    final storedDate = prefs != null
        ? prefs.getString('$_dateKeyPrefix$uid')
        : _memoryFallback['$_dateKeyPrefix$uid'] as String?;
    final current = storedDate == today
        ? (prefs != null
            ? (prefs.getInt('$_countKeyPrefix$uid') ?? 0)
            : (_memoryFallback['$_countKeyPrefix$uid'] as int? ?? 0))
        : 0;
    final next = current + 1;
    if (prefs != null) {
      await prefs.setString('$_dateKeyPrefix$uid', today);
      await prefs.setInt('$_countKeyPrefix$uid', next);
    } else {
      _memoryFallback['$_dateKeyPrefix$uid'] = today;
      _memoryFallback['$_countKeyPrefix$uid'] = next;
    }
    if (kDebugMode) {
      final rem = (dailyVoiceLimit - next).clamp(0, dailyVoiceLimit);
      debugPrint(
        '[VOICE_LIMIT] event=count used=$next remaining=$rem dayKey=$today',
      );
    }
    await _sync(today, next);
    return next;
  }

  Future<void> syncToWidget(String uid) async {
    final today = _todayCairo();
    final used = await getUsedToday(uid);
    await _sync(today, used);
  }

  Future<void> clearForAccount(String uid) async {
    final prefs = await _safePrefs();
    if (prefs != null) {
      await prefs.remove('$_dateKeyPrefix$uid');
      await prefs.remove('$_countKeyPrefix$uid');
    } else {
      _memoryFallback.remove('$_dateKeyPrefix$uid');
      _memoryFallback.remove('$_countKeyPrefix$uid');
    }
    final today = _todayCairo();
    if (kDebugMode) {
      debugPrint(
        '[VOICE_LIMIT] event=reset used=0 remaining=$dailyVoiceLimit dayKey=$today',
      );
    }
    await _sync(today, 0);
  }

  Future<void> _sync(String cairoDate, int count) async {
    final syncFn = _onSyncWidget;
    if (syncFn == null) return;
    try {
      await syncFn(cairoDate: cairoDate, count: count);
    } catch (_) {}
  }
}
