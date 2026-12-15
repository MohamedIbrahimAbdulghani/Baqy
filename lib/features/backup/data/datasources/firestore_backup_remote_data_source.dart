import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/models/backup_meta.dart';
import 'backup_remote_data_source.dart';

class FirestoreBackupRemoteDataSource
    implements BackupRemoteDataSource, BackupHistoryRemoteDataSource {
  final FirebaseFirestore _firestore;
  final String _collectionName;

  FirestoreBackupRemoteDataSource([
    FirebaseFirestore? firestore,
    String? collectionName,
  ])  : _firestore = firestore ?? FirebaseFirestore.instance,
        _collectionName =
            collectionName ?? (kDebugMode ? 'backup_debug' : 'backup') {
    // Disable local Firestore cache as required: no unencrypted data stored outside encrypted DB
    try {
      _firestore.settings = const Settings(persistenceEnabled: false);
    } catch (_) {}
  }

  CollectionReference<Map<String, dynamic>> _backupCol(String uid) =>
      _firestore.collection('users').doc(uid).collection(_collectionName);

  BackupMeta _parseMeta(Map<String, dynamic> data) {
    DateTime parsedDate;
    final rawUpdated = data['updatedAt'];
    if (rawUpdated is Timestamp) {
      parsedDate = rawUpdated.toDate();
    } else if (rawUpdated is String) {
      parsedDate = DateTime.tryParse(rawUpdated) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    final rawCounts = data['tableCounts'] as Map<String, dynamic>? ?? {};
    final tableCounts =
        rawCounts.map((k, v) => MapEntry(k, (v as num).toInt()));

    return BackupMeta(
      schemaVersion: (data['schemaVersion'] as num?)?.toInt() ?? 0,
      chunkCount: (data['chunkCount'] as num?)?.toInt() ?? 0,
      updatedAt: parsedDate,
      tableCounts: tableCounts,
      contentHash: data['contentHash'] as String? ?? '',
    );
  }

  @override
  Future<BackupMeta?> getMeta(String uid) async {
    try {
      final docRef = _backupCol(uid).doc('meta');

      final snapshot = await docRef.get().timeout(const Duration(seconds: 8));

      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }

      return _parseMeta(snapshot.data()!);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE_ERROR] getMeta failed: $e\n$st');
      }
      return null;
    }
  }

  @override
  Stream<BackupMeta?> watchMeta(String uid) {
    final docRef = _backupCol(uid).doc('meta');

    return docRef.snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return _parseMeta(snapshot.data()!);
    }).handleError((e, st) {
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE_ERROR] watchMeta error: $e\n$st');
      }
      return null;
    });
  }

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async {
    return _fetchChunksWithPrefix(
      backupCol: _backupCol(uid),
      prefix: 'chunk_',
      chunkCount: chunkCount,
    );
  }

  Future<List<Uint8List>> _fetchChunksWithPrefix({
    required CollectionReference<Map<String, dynamic>> backupCol,
    required String prefix,
    required int chunkCount,
  }) async {
    final docSnaps = await Future.wait([
      for (int i = 0; i < chunkCount; i++)
        backupCol.doc('$prefix$i').get().timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw TimeoutException('Timed out fetching $prefix$i from Firestore'),
        ),
    ]);

    final chunks = <Uint8List>[];
    for (int i = 0; i < chunkCount; i++) {
      final docSnap = docSnaps[i];
      if (!docSnap.exists || docSnap.data() == null) {
        throw Exception('Missing chunk $prefix$i in Firestore');
      }
      final data = docSnap.data()!;
      final blob = data['data'];
      if (blob is Blob) {
        chunks.add(blob.bytes);
      } else if (blob is Uint8List) {
        chunks.add(blob);
      } else if (blob is List) {
        chunks.add(Uint8List.fromList(blob.cast<int>()));
      } else {
        throw Exception('Invalid chunk data format for $prefix$i: ${blob?.runtimeType}');
      }
    }

    return chunks;
  }

  @override
  Future<List<BackupHistoryEntry>> getHistoryMetas(String uid) async {
    final backupCol = _backupCol(uid);
    final entries = <BackupHistoryEntry>[];
    for (int slot = 1; slot <= BackupHistoryRemoteDataSource.maxHistorySlots; slot++) {
      try {
        final snap = await backupCol
            .doc('hist_${slot}_meta')
            .get()
            .timeout(const Duration(seconds: 6));
        if (snap.exists && snap.data() != null) {
          entries.add(
            BackupHistoryEntry(slot: slot, meta: _parseMeta(snap.data()!)),
          );
        }
      } catch (_) {}
    }
    return entries;
  }

  @override
  Future<List<Uint8List>> getHistoryChunks(
    String uid,
    int slot,
    int chunkCount,
  ) {
    return _fetchChunksWithPrefix(
      backupCol: _backupCol(uid),
      prefix: 'hist_${slot}_chunk_',
      chunkCount: chunkCount,
    );
  }

  Future<void> _rotateHistoryBeforeOverwrite({
    required CollectionReference<Map<String, dynamic>> backupCol,
    required DocumentSnapshot<Map<String, dynamic>> existingMetaSnap,
    required String incomingHash,
  }) async {
    try {
      final data = existingMetaSnap.data();
      if (!existingMetaSnap.exists || data == null) return;
      final existingHash = data['contentHash'] as String? ?? '';
      if (existingHash.isEmpty || existingHash == incomingHash) return;
      final existingChunkCount = (data['chunkCount'] as num?)?.toInt() ?? 0;
      if (existingChunkCount <= 0) return;

      for (int slot = BackupHistoryRemoteDataSource.maxHistorySlots - 1;
          slot >= 1;
          slot--) {
        final srcMeta = await backupCol
            .doc('hist_${slot}_meta')
            .get()
            .timeout(const Duration(seconds: 6));
        if (!srcMeta.exists || srcMeta.data() == null) continue;
        final srcData = srcMeta.data()!;
        final srcChunksCount = (srcData['chunkCount'] as num?)?.toInt() ?? 0;
        if (srcChunksCount <= 0) continue;
        final srcChunks = await _fetchChunksWithPrefix(
          backupCol: backupCol,
          prefix: 'hist_${slot}_chunk_',
          chunkCount: srcChunksCount,
        );
        final dstSlot = slot + 1;
        final batch = _firestore.batch();
        batch.set(backupCol.doc('hist_${dstSlot}_meta'), srcData);
        for (int i = 0; i < srcChunks.length; i++) {
          batch.set(backupCol.doc('hist_${dstSlot}_chunk_$i'), {
            'data': Blob(srcChunks[i]),
          });
        }
        await batch.commit().timeout(const Duration(seconds: 10));
      }

      final currentChunks = await _fetchChunksWithPrefix(
        backupCol: backupCol,
        prefix: 'chunk_',
        chunkCount: existingChunkCount,
      );
      final batch = _firestore.batch();
      batch.set(backupCol.doc('hist_1_meta'), data);
      for (int i = 0; i < currentChunks.length; i++) {
        batch.set(backupCol.doc('hist_1_chunk_$i'), {
          'data': Blob(currentChunks[i]),
        });
      }
      await batch.commit().timeout(const Duration(seconds: 10));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE] History rotation skipped: $e');
      }
    }
  }

  static const int maxChunkCleanupLimit = 500;
  static const int _maxBatchOps = 450;
  static const int _probePageSize = 10;

  Future<List<DocumentReference<Map<String, dynamic>>>> _collectExistingChunkRefs({
    required CollectionReference<Map<String, dynamic>> backupCol,
    required int startIndex,
  }) async {
    final refs = <DocumentReference<Map<String, dynamic>>>[];
    for (int index = startIndex; index < maxChunkCleanupLimit; index += _probePageSize) {
      final end = (index + _probePageSize < maxChunkCleanupLimit)
          ? index + _probePageSize
          : maxChunkCleanupLimit;
      final snaps = await Future.wait([
        for (int i = index; i < end; i++)
          backupCol.doc('chunk_$i').get().timeout(const Duration(seconds: 8)),
      ]);
      for (int offset = 0; offset < snaps.length; offset++) {
        if (!snaps[offset].exists) {
          return refs;
        }
        refs.add(backupCol.doc('chunk_${index + offset}'));
      }
    }
    return refs;
  }

  Future<void> _commitDeleteRefs(
    List<DocumentReference<Map<String, dynamic>>> refs, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    for (int start = 0; start < refs.length; start += _maxBatchOps) {
      final end = (start + _maxBatchOps < refs.length)
          ? start + _maxBatchOps
          : refs.length;
      final batch = _firestore.batch();
      for (int i = start; i < end; i++) {
        batch.delete(refs[i]);
      }
      await batch.commit().timeout(timeout);
    }
  }

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {
    final backupCol = _backupCol(uid);

    final metaRef = backupCol.doc('meta');
    final metaData = <String, dynamic>{
      'schemaVersion': meta.schemaVersion,
      'chunkCount': chunks.length,
      'updatedAt': FieldValue.serverTimestamp(),
      'tableCounts': meta.tableCounts,
      'contentHash': meta.contentHash,
    };

    // Determine obsolete old chunks using the previous meta document's chunkCount,
    // or by probing sequentially if meta is missing.
    final obsoleteRefs = <DocumentReference<Map<String, dynamic>>>[];
    try {
      final existingMetaSnap =
          await metaRef.get().timeout(const Duration(seconds: 8));
      await _rotateHistoryBeforeOverwrite(
        backupCol: backupCol,
        existingMetaSnap: existingMetaSnap,
        incomingHash: meta.contentHash,
      );
      if (existingMetaSnap.exists && existingMetaSnap.data() != null) {
        final previousChunkCount =
            (existingMetaSnap.data()!['chunkCount'] as num?)?.toInt() ?? 0;
        for (int i = chunks.length; i < previousChunkCount; i++) {
          obsoleteRefs.add(backupCol.doc('chunk_$i'));
        }
      } else {
        obsoleteRefs.addAll(
          await _collectExistingChunkRefs(
            backupCol: backupCol,
            startIndex: chunks.length,
          ),
        );
      }
    } catch (_) {
      for (int i = chunks.length; i < chunks.length + 10; i++) {
        obsoleteRefs.add(backupCol.doc('chunk_$i'));
      }
    }

    try {
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE] Committing batch, chunks=${chunks.length}');
      }
      final totalOps = 1 + chunks.length + obsoleteRefs.length;
      if (totalOps <= _maxBatchOps) {
        final batch = _firestore.batch();
        batch.set(metaRef, metaData);
        for (int i = 0; i < chunks.length; i++) {
          batch.set(backupCol.doc('chunk_$i'), {'data': Blob(chunks[i])});
        }
        for (final ref in obsoleteRefs) {
          batch.delete(ref);
        }
        await batch.commit().timeout(const Duration(seconds: 10));
      } else {
        if (chunks.isEmpty) {
          final batch = _firestore.batch();
          batch.set(metaRef, metaData);
          await batch.commit().timeout(const Duration(seconds: 10));
        } else {
          const chunkBatchLimit = _maxBatchOps - 1;
          for (int start = 0; start < chunks.length; start += chunkBatchLimit) {
            final end = (start + chunkBatchLimit < chunks.length)
                ? start + chunkBatchLimit
                : chunks.length;
            final batch = _firestore.batch();
            for (int i = start; i < end; i++) {
              batch.set(backupCol.doc('chunk_$i'), {'data': Blob(chunks[i])});
            }
            if (end == chunks.length) {
              batch.set(metaRef, metaData);
            }
            await batch.commit().timeout(const Duration(seconds: 10));
          }
        }
        if (obsoleteRefs.isNotEmpty) {
          await _commitDeleteRefs(
            obsoleteRefs,
            timeout: const Duration(seconds: 10),
          );
        }
      }
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE] Batch committed successfully!');
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE_ERROR] batch.commit failed: $e\n$st');
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteBackup(String uid) async {
    try {
      final backupCol = _backupCol(uid);
      final metaRef = backupCol.doc('meta');
      final metaSnap = await metaRef.get().timeout(const Duration(seconds: 8));

      final refsToDelete = <DocumentReference<Map<String, dynamic>>>[];
      if (metaSnap.exists && metaSnap.data() != null) {
        refsToDelete.add(metaRef);
        final chunkCount =
            (metaSnap.data()!['chunkCount'] as num?)?.toInt() ?? 0;
        for (int i = 0; i < chunkCount; i++) {
          refsToDelete.add(backupCol.doc('chunk_$i'));
        }
      } else {
        refsToDelete.addAll(
          await _collectExistingChunkRefs(
            backupCol: backupCol,
            startIndex: 0,
          ),
        );
      }

      if (refsToDelete.isNotEmpty) {
        await _commitDeleteRefs(refsToDelete);
      }
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE] Backup documents deleted');
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE_ERROR] deleteBackup failed: $e\n$st');
      }
    }
  }

  @override
  Future<void> deleteBackupStrict(String uid) async {
    final backupCol = _backupCol(uid);
    final metaRef = backupCol.doc('meta');
    final refsToDelete = <DocumentReference<Map<String, dynamic>>>[];

    bool useMeta = false;
    int chunkCount = 0;
    try {
      final metaSnap = await metaRef.get().timeout(const Duration(seconds: 8));
      if (metaSnap.exists && metaSnap.data() != null) {
        useMeta = true;
        refsToDelete.add(metaRef);
        chunkCount = (metaSnap.data()!['chunkCount'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {
      // Meta unreadable: fall back to probing chunk_0, chunk_1, ... and attempt deleting meta too
      refsToDelete.add(metaRef);
    }

    if (useMeta) {
      for (int i = 0; i < chunkCount; i++) {
        refsToDelete.add(backupCol.doc('chunk_$i'));
      }
    } else {
      refsToDelete.addAll(
        await _collectExistingChunkRefs(
          backupCol: backupCol,
          startIndex: 0,
        ),
      );
    }

    if (refsToDelete.isNotEmpty) {
      await _commitDeleteRefs(refsToDelete);
    }
  }

  static const Set<String> _agreedMetaFields = {
    'schemaVersion',
    'chunkCount',
    'updatedAt',
    'tableCounts',
    'contentHash',
  };

  @override
  Future<bool> cleanupLegacyMeta(String uid) async {
    try {
      final docRef = _backupCol(uid).doc('meta');

      final snap = await docRef
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 8));

      if (!snap.exists || snap.data() == null) {
        return true;
      }

      final extraKeys = snap
          .data()!
          .keys
          .where((key) => !_agreedMetaFields.contains(key))
          .toList();

      if (extraKeys.isEmpty) {
        return true;
      }

      final deleteUpdates = <String, dynamic>{
        for (final key in extraKeys) key: FieldValue.delete(),
      };

      await docRef.update(deleteUpdates).timeout(const Duration(seconds: 8));
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE] Cleaned up legacy meta fields');
      }
      return true;
    } catch (e) {
      // Silent on failure, never touching chunks
      if (kDebugMode) {
        debugPrint('[FIRESTORE_REMOTE] Silent error during cleanupLegacyMeta: $e');
      }
      return false;
    }
  }
}
