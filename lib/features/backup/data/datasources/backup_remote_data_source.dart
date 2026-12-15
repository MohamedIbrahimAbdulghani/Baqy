import 'dart:typed_data';
import '../../domain/models/backup_meta.dart';

abstract class BackupRemoteDataSource {
  /// Fetches backup metadata for [uid] with an 8-second timeout.
  Future<BackupMeta?> getMeta(String uid);

  /// Fetches [chunkCount] chunk documents for [uid].
  Future<List<Uint8List>> getChunks(String uid, int chunkCount);

  /// Streams real-time metadata changes for [uid] so other devices update instantaneously.
  Stream<BackupMeta?> watchMeta(String uid);

  /// Atomically writes [meta] and [chunks] in one WriteBatch and deletes old chunks.
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  });

  /// Deletes backup metadata and chunks from cloud storage for [uid].
  Future<void> deleteBackup(String uid);

  /// Strictly deletes backup metadata and chunks, rethrowing any error.
  Future<void> deleteBackupStrict(String uid);

  /// One-time cleanup: Deletes ONLY non-agreed legacy fields (e.g. 'userInfo',
  /// 'financialSummary', 'transactions') from the existing meta document using
  /// FieldValue.delete(), never touching the 5 agreed fields or chunks.
  /// Returns true only if confirmed clean / update succeeded on the server.
  Future<bool> cleanupLegacyMeta(String uid);
}

class BackupHistoryEntry {
  final int slot;
  final BackupMeta meta;

  const BackupHistoryEntry({
    required this.slot,
    required this.meta,
  });
}

abstract interface class BackupHistoryRemoteDataSource {
  static const int maxHistorySlots = 3;

  Future<List<BackupHistoryEntry>> getHistoryMetas(String uid);
  Future<List<Uint8List>> getHistoryChunks(String uid, int slot, int chunkCount);
}
