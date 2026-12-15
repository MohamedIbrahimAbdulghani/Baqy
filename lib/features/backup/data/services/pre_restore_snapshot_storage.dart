import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/backup_snapshot.dart';

/// Stores a local 24-hour safety snapshot of the device's data before a restore
/// overwrites the database, allowing the user to undo an accidental restore.
class PreRestoreSnapshotStorage {
  PreRestoreSnapshotStorage({
    Future<Directory> Function()? dirProvider,
    Future<SharedPreferences> Function()? prefsProvider,
    DateTime Function()? clock,
  })  : _dirProvider = dirProvider ?? getApplicationDocumentsDirectory,
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
        _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _dirProvider;
  final Future<SharedPreferences> Function() _prefsProvider;
  final DateTime Function() _clock;

  static const Duration ttl = Duration(hours: 24);
  static const String _tsKeyPrefix = 'backup_pre_restore_at_';
  static const String _filePrefix = 'baqy_pre_restore_';

  Future<File> _fileFor(String uid) async {
    final dir = await _dirProvider();
    final safeUid = uid.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File(p.join(dir.path, '$_filePrefix$safeUid.bin'));
  }

  Future<void> save({
    required String uid,
    required BackupSnapshot snapshot,
  }) async {
    try {
      final file = await _fileFor(uid);
      final jsonBytes = utf8.encode(jsonEncode(snapshot.toJson()));
      final compressed = gzip.encode(jsonBytes);
      await file.writeAsBytes(compressed, flush: true);

      final prefs = await _prefsProvider();
      await prefs.setInt(
        '$_tsKeyPrefix$uid',
        _clock().toUtc().millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  Future<bool> hasValidBackup(String uid) async {
    try {
      final prefs = await _prefsProvider();
      final savedMs = prefs.getInt('$_tsKeyPrefix$uid');
      if (savedMs == null) return false;
      final savedAt = DateTime.fromMillisecondsSinceEpoch(savedMs, isUtc: true);
      if (_clock().toUtc().difference(savedAt) >= ttl) {
        await clear(uid);
        return false;
      }
      final file = await _fileFor(uid);
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  Future<BackupSnapshot?> load(String uid) async {
    try {
      if (!await hasValidBackup(uid)) return null;
      final file = await _fileFor(uid);
      final compressed = await file.readAsBytes();
      final jsonStr = utf8.decode(gzip.decode(compressed));
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return BackupSnapshot.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear(String uid) async {
    try {
      final file = await _fileFor(uid);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
    try {
      final prefs = await _prefsProvider();
      await prefs.remove('$_tsKeyPrefix$uid');
    } catch (_) {}
  }

  static Future<void> clearAllFiles({
    Future<Directory> Function()? dirProvider,
  }) async {
    try {
      final dir = await (dirProvider ?? getApplicationDocumentsDirectory)();
      if (!await dir.exists()) return;
      await for (final entity in dir.list()) {
        if (entity is File && p.basename(entity.path).startsWith(_filePrefix)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}
