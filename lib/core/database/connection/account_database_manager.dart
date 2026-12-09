import 'dart:io';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_database.dart';
import 'db_connection.dart';
import 'secure_key_storage.dart';
import '../../utils/account_hash_helper.dart';

class DatabaseKeyRecoveryException implements Exception {
  final String accountId;
  final File databaseFile;

  const DatabaseKeyRecoveryException({
    required this.accountId,
    required this.databaseFile,
  });

  @override
  String toString() =>
      'DatabaseKeyRecoveryException: Encryption key cannot be read for account $accountId with existing file ${databaseFile.path}';
}

class AccountDatabaseManager {
  AccountDatabaseManager({
    FlutterSecureStorage? secureStorage,
    this._sharedPreferences,
    Future<Directory> Function()? documentsDirectoryProvider,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _docsDirProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _sharedPreferences;
  final Future<Directory> Function() _docsDirProvider;

  static const String legacyFileName = 'baqy_encrypted.sqlite';
  static const String legacyKeyName = 'baqy_db_encryption_key';
  static const String prefsClaimedBy = 'legacy_db_claimed_by';

  Future<SharedPreferences> _getPrefs() async {
    return _sharedPreferences ??= await SharedPreferences.getInstance();
  }

  String getDatabaseFileName(String accountId) {
    final shortId = AccountHashHelper.deriveIdentifier(accountId);
    return 'baqy_encrypted_$shortId.sqlite';
  }

  String getKeyStorageKey(String accountId) {
    final shortId = AccountHashHelper.deriveIdentifier(accountId);
    return 'baqy_db_encryption_key_$shortId';
  }

  Future<AppDatabase> openDatabaseForAccount(String accountId) async {
    final shortId = AccountHashHelper.deriveIdentifier(accountId);
    final docsDir = await _docsDirProvider();
    final prefs = await _getPrefs();

    final legacyFile = File(p.join(docsDir.path, legacyFileName));
    final accountFile =
        File(p.join(docsDir.path, 'baqy_encrypted_$shortId.sqlite'));
    final accountKeyName = 'baqy_db_encryption_key_$shortId';

    final claimedBy = prefs.getString(prefsClaimedBy);

    // 1. Check if legacy database exists and hasn't been claimed yet and accountFile does not already exist
    if (claimedBy == null && await legacyFile.exists() && !await accountFile.exists()) {
      try {
        final legacyKey = await _secureStorage.read(key: legacyKeyName);
        if (legacyKey != null && legacyKey.isNotEmpty) {
          await _secureStorage.write(key: accountKeyName, value: legacyKey);
          try {
            await _secureStorage.delete(key: legacyKeyName);
          } catch (_) {}
        }

        // Copy legacy database to account database
        await legacyFile.copy(accountFile.path);

        // Verify copy integrity
        if (!await accountFile.exists() ||
            await accountFile.length() != await legacyFile.length()) {
          throw Exception('Failed to verify migrated database file');
        }

        // Mark legacy DB claimed by this account
        await prefs.setString(prefsClaimedBy, shortId);

        // Safely attempt to remove legacy file; if held open, don't fail migration
        try {
          await legacyFile.delete();
        } catch (_) {}
      } catch (e) {
        // Migration safety: keep legacy file completely untouched
        if (await accountFile.exists()) {
          try {
            await accountFile.delete();
          } catch (_) {}
        }
        rethrow;
      }
    }

    // 2. CHECK KEY AND EXISTING DATABASE INTEGRITY
    // If an encrypted accountFile exists, verify the encryption key can be read.
    // If the key cannot be read (read throws or returns null/empty), do NOT create a new key,
    // do NOT create or open an empty database, never delete or overwrite the old file.
    if (await accountFile.exists()) {
      String? existingKey;
      bool keyReadFailed = false;
      try {
        existingKey = await _secureStorage.read(key: accountKeyName);
      } catch (_) {
        keyReadFailed = true;
      }

      if (keyReadFailed || existingKey == null || existingKey.isEmpty) {
        throw DatabaseKeyRecoveryException(
          accountId: accountId,
          databaseFile: accountFile,
        );
      }
    }

    final keyStorage = AccountDatabaseKeyStorage(
      storageKey: accountKeyName,
      storage: _secureStorage,
      databaseFile: accountFile,
    );

    return AppDatabase(
      openEncryptedConnection(
        file: accountFile,
        keyStorage: keyStorage,
      ),
    );
  }

  /// Called ONLY after the user confirms restoration in the KeyRecoveryDialog.
  /// Safely preserves the old unopenable file (never deletes or overwrites it),
  /// generates a fresh key, creates a new database connection, and returns it.
  Future<AppDatabase> restoreDatabaseAfterConfirmation(String accountId) async {
    final shortId = AccountHashHelper.deriveIdentifier(accountId);
    final docsDir = await _docsDirProvider();
    final accountFile =
        File(p.join(docsDir.path, 'baqy_encrypted_$shortId.sqlite'));
    final accountKeyName = 'baqy_db_encryption_key_$shortId';

    // Preserve the old file if it exists by renaming it with a timestamp
    if (await accountFile.exists()) {
      final preservedName =
          'baqy_encrypted_${shortId}_preserved_${DateTime.now().millisecondsSinceEpoch}.sqlite';
      final preservedFile = File(p.join(docsDir.path, preservedName));
      await accountFile.rename(preservedFile.path);
    }

    // Generate a fresh 256-bit key for the new database
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final newKey = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _secureStorage.write(key: accountKeyName, value: newKey);

    final keyStorage = AccountDatabaseKeyStorage(
      storageKey: accountKeyName,
      storage: _secureStorage,
      databaseFile: accountFile,
    );

    return AppDatabase(
      openEncryptedConnection(
        file: accountFile,
        keyStorage: keyStorage,
      ),
    );
  }

  /// Deletes all local encrypted SQLite database files (and SQLite sidecars)
  /// during full account deletion.
  Future<void> deleteAllLocalDatabases() async {
    final docsDir = await _docsDirProvider();
    if (!await docsDir.exists()) return;
    await for (final entity in docsDir.list()) {
      if (entity is File) {
        final name = p.basename(entity.path);
        if (name.startsWith('baqy_encrypted') &&
            (name.endsWith('.sqlite') ||
                name.endsWith('.sqlite-wal') ||
                name.endsWith('.sqlite-shm') ||
                name.endsWith('.sqlite-journal'))) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }
  }
}

class AccountDatabaseKeyStorage implements DatabaseKeyStorage {
  AccountDatabaseKeyStorage({
    required this._storageKey,
    required this._storage,
    this.databaseFile,
  });

  final String _storageKey;
  final FlutterSecureStorage _storage;
  final File? databaseFile;

  @override
  Future<String> getOrCreateKey() async {
    String? existingKey;
    try {
      existingKey = await _storage.read(key: _storageKey);
    } catch (_) {}

    if (existingKey != null && existingKey.isNotEmpty) {
      return existingKey;
    }

    // If an existing database file is present on disk, NEVER generate a new key!
    if (databaseFile != null && await databaseFile!.exists()) {
      throw DatabaseKeyRecoveryException(
        accountId: _storageKey,
        databaseFile: databaseFile!,
      );
    }

    // Generate 32 cryptographically secure random bytes (256-bit key)
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final newKey = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    await _storage.write(key: _storageKey, value: newKey);
    return newKey;
  }

  @override
  Future<void> clearKey() async {
    await _storage.delete(key: _storageKey);
  }
}
