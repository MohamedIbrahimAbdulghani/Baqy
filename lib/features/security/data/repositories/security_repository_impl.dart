import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/security_settings.dart';
import '../../domain/repositories/security_repository.dart';

class SecurityRepositoryImpl implements SecurityRepository {
  SecurityRepositoryImpl({
    FlutterSecureStorage? secureStorage,
    SharedPreferences? prefs,
    LocalAuthentication? localAuth,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _prefsInstance = prefs,
        _localAuth = localAuth ?? LocalAuthentication();

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _prefsInstance;
  final LocalAuthentication _localAuth;

  static const String _pinKey = 'baqy_user_passcode_hash';
  static const String _saltKey = 'baqy_user_passcode_salt';
  static const String _appLockEnabledKey = 'baqy_app_lock_enabled';
  static const String _biometricsEnabledKey = 'baqy_biometrics_enabled';
  static const String _lockOnExitEnabledKey = 'baqy_lock_on_exit_enabled';
  static const String _failedAttemptsKey = 'baqy_security_failed_attempts';
  static const String _lockedUntilKey = 'baqy_security_locked_until_ms';

  static const String _pbkdf2Prefix = 'pbkdf2_sha256';
  static const int _pbkdf2Iterations = 120000;
  static const int _saltByteLength = 16;
  static const String _legacySalt = 'baqy_salt_financial_sec_2026';

  static const int maxFailedAttempts = 5;
  static const int lockoutSeconds = 60;

  static bool _biometricPromptActive = false;

  @override
  bool get isBiometricPromptActive => _biometricPromptActive;

  @override
  bool get isAppLockEnabledSync {
    final prefs = _prefsInstance;
    if (prefs == null) return false;
    return prefs.getBool(_appLockEnabledKey) ?? false;
  }

  Future<SharedPreferences> _getPrefs() async {
    return _prefsInstance ??= await SharedPreferences.getInstance();
  }

  String _legacyHashPin(String pin) {
    return sha256.convert(utf8.encode('$pin:$_legacySalt')).toString();
  }

  Future<Uint8List> _getOrCreateInstallSalt() async {
    final existing = await _secureStorage.read(key: _saltKey);
    if (existing != null && existing.isNotEmpty) {
      try {
        final decoded = base64Decode(existing);
        if (decoded.length >= _saltByteLength) {
          return Uint8List.fromList(decoded);
        }
      } catch (_) {}
    }

    final random = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(_saltByteLength, (_) => random.nextInt(256)),
    );
    await _secureStorage.write(key: _saltKey, value: base64Encode(salt));
    return salt;
  }

  Uint8List _pbkdf2HmacSha256(String pin, Uint8List salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(pin));
    final initialInput = Uint8List(salt.length + 4)
      ..setRange(0, salt.length, salt)
      ..[salt.length] = 0
      ..[salt.length + 1] = 0
      ..[salt.length + 2] = 0
      ..[salt.length + 3] = 1;

    var u = hmac.convert(initialInput).bytes;
    final result = Uint8List.fromList(u);

    for (var iter = 1; iter < iterations; iter++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  String _formatPbkdf2Hash(
    String pin,
    Uint8List salt, {
    int iterations = _pbkdf2Iterations,
  }) {
    final derived = _pbkdf2HmacSha256(pin, salt, iterations);
    return '$_pbkdf2Prefix\$$iterations\$${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  bool _constantTimeEqualsBytes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  bool _constantTimeEqualsStrings(String a, String b) {
    return _constantTimeEqualsBytes(utf8.encode(a), utf8.encode(b));
  }

  Future<void> _migrateAttemptCountersIfNeeded(SharedPreferences prefs) async {
    final hasLegacyAttempts = prefs.containsKey(_failedAttemptsKey);
    final hasLegacyLockout = prefs.containsKey(_lockedUntilKey);
    if (!hasLegacyAttempts && !hasLegacyLockout) return;

    final legacyAttempts = prefs.getInt(_failedAttemptsKey);
    final legacyLockedUntil = prefs.getInt(_lockedUntilKey);

    final existingAttempts = await _secureStorage.read(key: _failedAttemptsKey);
    final existingLocked = await _secureStorage.read(key: _lockedUntilKey);

    if (existingAttempts == null &&
        legacyAttempts != null &&
        legacyAttempts > 0) {
      await _secureStorage.write(
        key: _failedAttemptsKey,
        value: legacyAttempts.toString(),
      );
    }
    if (existingLocked == null &&
        legacyLockedUntil != null &&
        legacyLockedUntil > 0) {
      await _secureStorage.write(
        key: _lockedUntilKey,
        value: legacyLockedUntil.toString(),
      );
    }

    if (hasLegacyAttempts) {
      await prefs.remove(_failedAttemptsKey);
    }
    if (hasLegacyLockout) {
      await prefs.remove(_lockedUntilKey);
    }
  }

  Future<int> _readFailedAttempts() async {
    final raw = await _secureStorage.read(key: _failedAttemptsKey);
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<int?> _readLockedUntilMs() async {
    final raw = await _secureStorage.read(key: _lockedUntilKey);
    return int.tryParse(raw ?? '');
  }

  @override
  Future<SecuritySettings> getSettings() async {
    final prefs = await _getPrefs();
    await _migrateAttemptCountersIfNeeded(prefs);

    final isAppLockEnabled = prefs.getBool(_appLockEnabledKey) ?? false;
    final isBiometricsEnabled = prefs.getBool(_biometricsEnabledKey) ?? false;
    final lockOnExit = prefs.getBool(_lockOnExitEnabledKey) ?? true;
    var failedAttempts = await _readFailedAttempts();
    final lockedUntilMs = await _readLockedUntilMs();
    final hasPinSet = await hasPin();
    final isBiometricsSupported = await isBiometricsAvailable();

    DateTime? lockedUntil;
    if (lockedUntilMs != null && lockedUntilMs > 0) {
      final date = DateTime.fromMillisecondsSinceEpoch(lockedUntilMs);
      if (DateTime.now().isBefore(date)) {
        lockedUntil = date;
      } else {
        // Expired lockout: clear it
        await _secureStorage.delete(key: _lockedUntilKey);
        await _secureStorage.write(key: _failedAttemptsKey, value: '0');
        failedAttempts = 0;
      }
    }

    return SecuritySettings(
      isAppLockEnabled: isAppLockEnabled && hasPinSet,
      isBiometricsEnabled: isBiometricsEnabled && isBiometricsSupported,
      lockOnExit: lockOnExit,
      failedAttempts: failedAttempts,
      lockedUntil: lockedUntil,
      hasPinSet: hasPinSet,
      isBiometricsSupported: isBiometricsSupported,
    );
  }

  @override
  Future<bool> isBiometricsAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticateWithBiometrics({
    required String localizedReason,
  }) async {
    _biometricPromptActive = true;
    try {
      final isAvailable = await isBiometricsAvailable();
      if (!isAvailable) return false;

      final success = await _localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (success) {
        await resetFailedAttempts();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      // Small buffer to allow Android window focus to transition back to resumed
      await Future.delayed(const Duration(milliseconds: 300));
      _biometricPromptActive = false;
    }
  }

  @override
  Future<bool> hasPin() async {
    try {
      final hash = await _secureStorage.read(key: _pinKey);
      return hash != null && hash.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> verifyPin(String pin) async {
    try {
      final storedHash = await _secureStorage.read(key: _pinKey);
      if (storedHash == null || storedHash.isEmpty) return false;

      if (storedHash.startsWith('$_pbkdf2Prefix\$')) {
        final parts = storedHash.split('\$');
        if (parts.length != 4) {
          await recordFailedAttempt();
          return false;
        }
        final iterations = int.tryParse(parts[1]);
        if (iterations == null || iterations <= 0) {
          await recordFailedAttempt();
          return false;
        }
        final salt = Uint8List.fromList(base64Decode(parts[2]));
        final expectedBytes = base64Decode(parts[3]);
        final actualBytes = _pbkdf2HmacSha256(pin, salt, iterations);

        if (_constantTimeEqualsBytes(actualBytes, expectedBytes)) {
          await resetFailedAttempts();
          return true;
        }
        await recordFailedAttempt();
        return false;
      }

      // Backward compatibility: verify legacy SHA-256 hash and silently upgrade
      final legacyInputHash = _legacyHashPin(pin);
      if (_constantTimeEqualsStrings(storedHash, legacyInputHash)) {
        final salt = await _getOrCreateInstallSalt();
        final upgradedHash = _formatPbkdf2Hash(pin, salt);
        await _secureStorage.write(key: _pinKey, value: upgradedHash);
        await resetFailedAttempts();
        return true;
      }

      await recordFailedAttempt();
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> savePin(String pin) async {
    final salt = await _getOrCreateInstallSalt();
    final hash = _formatPbkdf2Hash(pin, salt);
    await _secureStorage.write(key: _pinKey, value: hash);
    final prefs = await _getPrefs();
    await prefs.setBool(_appLockEnabledKey, true);
    await prefs.setBool(_lockOnExitEnabledKey, true);
    await resetFailedAttempts();
  }

  @override
  Future<void> removePin() async {
    await _secureStorage.delete(key: _pinKey);
    final prefs = await _getPrefs();
    await prefs.setBool(_appLockEnabledKey, false);
    await prefs.setBool(_biometricsEnabledKey, false);
    await resetFailedAttempts();
  }

  @override
  Future<void> setAppLockEnabled(bool enabled) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_appLockEnabledKey, enabled);
    if (!enabled) {
      await prefs.setBool(_biometricsEnabledKey, false);
    }
  }

  @override
  Future<void> setBiometricsEnabled(bool enabled) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_biometricsEnabledKey, enabled);
  }

  @override
  Future<void> setLockOnExitEnabled(bool enabled) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_lockOnExitEnabledKey, enabled);
  }

  @override
  Future<SecuritySettings> recordFailedAttempt() async {
    final prefs = await _getPrefs();
    await _migrateAttemptCountersIfNeeded(prefs);

    final current = (await _readFailedAttempts()) + 1;
    await _secureStorage.write(
      key: _failedAttemptsKey,
      value: current.toString(),
    );

    DateTime? lockedUntil;
    if (current >= maxFailedAttempts) {
      lockedUntil = DateTime.now().add(const Duration(seconds: lockoutSeconds));
      await _secureStorage.write(
        key: _lockedUntilKey,
        value: lockedUntil.millisecondsSinceEpoch.toString(),
      );
    }

    final isAppLockEnabled = prefs.getBool(_appLockEnabledKey) ?? false;
    final isBiometricsEnabled = prefs.getBool(_biometricsEnabledKey) ?? false;
    final lockOnExit = prefs.getBool(_lockOnExitEnabledKey) ?? true;
    final hasPinSet = await hasPin();
    final isBiometricsSupported = await isBiometricsAvailable();

    return SecuritySettings(
      isAppLockEnabled: isAppLockEnabled && hasPinSet,
      isBiometricsEnabled: isBiometricsEnabled && isBiometricsSupported,
      lockOnExit: lockOnExit,
      failedAttempts: current,
      lockedUntil: lockedUntil,
      hasPinSet: hasPinSet,
      isBiometricsSupported: isBiometricsSupported,
    );
  }

  @override
  Future<void> resetFailedAttempts() async {
    final prefs = await _getPrefs();
    await _migrateAttemptCountersIfNeeded(prefs);
    await _secureStorage.write(key: _failedAttemptsKey, value: '0');
    await _secureStorage.delete(key: _lockedUntilKey);
  }
}
