import 'package:shared_preferences/shared_preferences.dart';

/// Persists per-Gamaeya payout reminder preferences (`enabled`, `offsetDays`)
/// in [SharedPreferences], keeping an in-memory cache for fast synchronous access and tests.
class GamaeyaReminderPrefs {
  static const String _keyPrefix = 'gamaeya_payout_reminder_v1_';

  final Map<int, ({bool enabled, int offsetDays})> _cache = {};

  Future<({bool enabled, int offsetDays})> getSettings(int gamaeyaId) async {
    final cached = _cache[gamaeyaId];
    if (cached != null) return cached;

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_keyPrefix$gamaeyaId');
      if (raw != null) {
        final parts = raw.split(':');
        if (parts.length == 2) {
          final enabled = parts[0] == '1';
          final offset = int.tryParse(parts[1]) ?? 1;
          final normalizedOffset =
              (offset == 0 || offset == 1 || offset == 3) ? offset : 1;
          final parsed = (enabled: enabled, offsetDays: normalizedOffset);
          _cache[gamaeyaId] = parsed;
          return parsed;
        }
      }
    } catch (_) {}

    return const (enabled: true, offsetDays: 1);
  }

  Future<void> setSettings({
    required int gamaeyaId,
    required bool enabled,
    required int offsetDays,
  }) async {
    final normalizedOffset =
        (offsetDays == 0 || offsetDays == 1 || offsetDays == 3) ? offsetDays : 1;
    _cache[gamaeyaId] = (enabled: enabled, offsetDays: normalizedOffset);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_keyPrefix$gamaeyaId',
        '${enabled ? 1 : 0}:$normalizedOffset',
      );
    } catch (_) {}
  }

  Future<void> removeSettings(int gamaeyaId) async {
    _cache.remove(gamaeyaId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_keyPrefix$gamaeyaId');
    } catch (_) {}
  }
}
