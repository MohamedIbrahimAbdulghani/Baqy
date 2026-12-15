import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart' show TableUpdate;
import '../../../../core/database/app_database.dart';
import '../../../../core/services/notification_service.dart';
import '../../../debts/domain/models/debt_item.dart';
import '../../../expected_income/domain/models/expected_income_frequency.dart';
import '../../../expected_income/domain/models/expected_income_plan.dart';
import '../../../expected_income/domain/models/expected_income_receipt.dart';
import '../../../expected_income/domain/models/expected_income_receipt_part.dart';
import '../../../reminders/domain/models/reminder_item.dart';
import '../../domain/exceptions/backup_exceptions.dart';
import '../../domain/models/backup_meta.dart';
import '../../domain/models/backup_snapshot.dart';
import '../../domain/repositories/backup_repository.dart';
import '../datasources/backup_remote_data_source.dart';
import '../services/pre_restore_snapshot_storage.dart';

const int kMaxChunkSizeBytes = 700 * 1024; // 700 KB per chunk

class ProcessedBackupData {
  final String contentHash;
  final List<Uint8List> chunks;
  final Map<String, int> tableCounts;

  const ProcessedBackupData({
    required this.contentHash,
    required this.chunks,
    required this.tableCounts,
  });
}

/// Top-level function for background isolate compression & chunking
ProcessedBackupData isolateCompressAndChunk(Map<String, dynamic> rawJson) {
  final jsonString = jsonEncode(
    rawJson,
    toEncodable: (nonEncodable) {
      if (nonEncodable is DateTime) {
        return nonEncodable.toUtc().toIso8601String();
      }
      return nonEncodable.toString();
    },
  );
  final uncompressedBytes = utf8.encode(jsonString);
  final contentHash = sha256.convert(uncompressedBytes).toString();

  final compressedBytes = Uint8List.fromList(gzip.encode(uncompressedBytes));

  final chunks = <Uint8List>[];
  int offset = 0;
  while (offset < compressedBytes.length) {
    final end = (offset + kMaxChunkSizeBytes < compressedBytes.length)
        ? offset + kMaxChunkSizeBytes
        : compressedBytes.length;
    chunks.add(Uint8List.sublistView(compressedBytes, offset, end));
    offset = end;
  }

  if (chunks.isEmpty) {
    chunks.add(Uint8List(0));
  }

  final tablesMap = rawJson['tables'] as Map<String, dynamic>? ?? {};
  final tableCounts = <String, int>{};
  tablesMap.forEach((k, v) {
    tableCounts[k] = (v is List) ? v.length : 0;
  });

  return ProcessedBackupData(
    contentHash: contentHash,
    chunks: chunks,
    tableCounts: tableCounts,
  );
}

/// Top-level function for background isolate reassembly, decompression & verification
BackupSnapshot _isolateReassembleAndDecompress(
  ({List<Uint8List> chunks, String expectedHash}) args,
) {
  final totalLength = args.chunks.fold<int>(0, (sum, c) => sum + c.length);
  final combined = Uint8List(totalLength);
  int offset = 0;
  for (final chunk in args.chunks) {
    combined.setRange(offset, offset + chunk.length, chunk);
    offset += chunk.length;
  }

  final decompressedBytes = gzip.decode(combined);
  final jsonString = utf8.decode(decompressedBytes);

  final calculatedHash = sha256.convert(utf8.encode(jsonString)).toString();
  if (calculatedHash != args.expectedHash) {
    throw const CorruptedBackupException(
      'Content hash mismatch between chunks and meta',
    );
  }

  final json = jsonDecode(jsonString) as Map<String, dynamic>;
  return BackupSnapshot.fromJson(json);
}

class BackupRepositoryImpl implements BackupRepository {
  final BackupRemoteDataSource _remoteDataSource;
  final PreRestoreSnapshotStorage _preRestoreStorage;
  bool _isRestoring = false;

  bool get isRestoring => _isRestoring;

  static const List<String> userTableNames = [
    'categories',
    'transactions',
    'user_rules',
    'month_budgets',
    'goals',
    'goal_savings',
    'reminders',
    'debts',
    'debt_payments',
    'expected_income_plans',
    'expected_income_receipts',
    'expected_income_receipt_parts',
    'gamaeyas',
    'gamaeya_payments',
    'gamaeya_refunds',
  ];

  BackupRepositoryImpl(
    this._remoteDataSource, {
    PreRestoreSnapshotStorage? preRestoreStorage,
  }) : _preRestoreStorage = preRestoreStorage ?? PreRestoreSnapshotStorage();

  @override
  Future<BackupSnapshot> exportSnapshot(AppDatabase db) async {
    final tables = <String, List<Map<String, dynamic>>>{};

    for (final table in userTableNames) {
      final rows = await db.customSelect('SELECT * FROM $table;').get();
      tables[table] = rows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList();
    }

    return BackupSnapshot(
      schemaVersion: db.schemaVersion,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      tables: tables,
    );
  }

  @override
  Future<bool> hasUserData(AppDatabase db) async {
    // Check if any non-default data exists
    final txRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM transactions;')
        .getSingle();
    if ((txRow.data['c'] as num? ?? 0) > 0) return true;

    final goalsRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM goals;')
        .getSingle();
    if ((goalsRow.data['c'] as num? ?? 0) > 0) return true;

    final budgetsRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM month_budgets;')
        .getSingle();
    if ((budgetsRow.data['c'] as num? ?? 0) > 0) return true;

    final remindersRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM reminders;')
        .getSingle();
    if ((remindersRow.data['c'] as num? ?? 0) > 0) return true;

    final debtsRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM debts;')
        .getSingle();
    if ((debtsRow.data['c'] as num? ?? 0) > 0) return true;

    final expectedIncomeRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM expected_income_plans;')
        .getSingle();
    if ((expectedIncomeRow.data['c'] as num? ?? 0) > 0) return true;

    final gamaeyasRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM gamaeyas;')
        .getSingle();
    if ((gamaeyasRow.data['c'] as num? ?? 0) > 0) return true;

    final gamaeyaPaymentsRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM gamaeya_payments;')
        .getSingle();
    if ((gamaeyaPaymentsRow.data['c'] as num? ?? 0) > 0) return true;

    final gamaeyaRefundsRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM gamaeya_refunds;')
        .getSingle();
    if ((gamaeyaRefundsRow.data['c'] as num? ?? 0) > 0) return true;

    final rulesRow = await db
        .customSelect('SELECT COUNT(*) AS c FROM user_rules;')
        .getSingle();
    if ((rulesRow.data['c'] as num? ?? 0) > 0) return true;

    // Check custom categories or changed category counts
    final customCats = await db
        .customSelect(
          'SELECT COUNT(*) AS c FROM categories WHERE is_default = 0;',
        )
        .getSingle();
    if ((customCats.data['c'] as num? ?? 0) > 0) return true;

    final allCats = await db
        .customSelect('SELECT COUNT(*) AS c FROM categories;')
        .getSingle();
    if ((allCats.data['c'] as num? ?? 0) !=
        AppDatabase.defaultCategoryDefinitions.length) {
      return true;
    }

    return false;
  }

  @override
  Future<BackupMeta?> getCloudBackupMeta(String uid) async {
    return _remoteDataSource.getMeta(uid);
  }

  @override
  Stream<BackupMeta?> watchCloudBackupMeta(String uid) {
    return _remoteDataSource.watchMeta(uid);
  }

  @override
  Future<bool> hasCloudBackup(String uid) async {
    final meta = await _remoteDataSource.getMeta(uid);
    return meta != null && meta.chunkCount > 0;
  }

  @override
  Future<BackupMeta> uploadBackup({
    required String uid,
    required AppDatabase db,
    String? knownContentHash,
  }) async {
    final hasData = await hasUserData(db);
    if (!hasData) {
      final cloudMeta = await _remoteDataSource.getMeta(uid);
      final backupExists = cloudMeta != null && cloudMeta.chunkCount > 0;

      // Rule: NEVER upload snapshot of an empty database if a cloud backup exists!
      if (backupExists) {
        throw const EmptyDatabaseOverwriteException();
      }
    }

    final snapshot = await exportSnapshot(db);
    final jsonMap = snapshot.toJson();

    // Run heavy compression & chunking in a background isolate via compute
    final processed = await compute(isolateCompressAndChunk, jsonMap);

    final meta = BackupMeta(
      schemaVersion: snapshot.schemaVersion,
      chunkCount: processed.chunks.length,
      updatedAt: DateTime.now().toUtc(),
      tableCounts: processed.tableCounts,
      contentHash: processed.contentHash,
    );

    // Skip network upload if content has not changed compared to known hash
    if (knownContentHash != null && meta.contentHash == knownContentHash) {
      return meta;
    }

    await _remoteDataSource.uploadBackup(
      uid: uid,
      meta: meta,
      chunks: processed.chunks,
    );

    return meta;
  }

  @override
  Future<void> restoreBackup({
    required String uid,
    required AppDatabase db,
    BackupMeta? remoteMeta,
  }) async {
    if (_isRestoring) {
      if (kDebugMode) {
        debugPrint(
          '[BACKUP_REPO] restoreBackup already in progress, skipping duplicate call.',
        );
      }
      return;
    }
    _isRestoring = true;
    try {
      final meta = remoteMeta ?? await _remoteDataSource.getMeta(uid);
      if (meta == null || meta.chunkCount == 0) {
        throw const BackupNotFoundException();
      }

      final chunks = await _remoteDataSource.getChunks(uid, meta.chunkCount);
      if (chunks.length != meta.chunkCount) {
        throw const CorruptedBackupException('Chunk count mismatch');
      }

      // Reassemble, decompress, and verify SHA-256 in isolate via compute
      final snapshot = await compute(_isolateReassembleAndDecompress, (
        chunks: chunks,
        expectedHash: meta.contentHash,
      ));

      // Save local pre-restore safety snapshot (24h undo) if device has data
      if (await hasUserData(db)) {
        final localSnapshot = await exportSnapshot(db);
        await _preRestoreStorage.save(uid: uid, snapshot: localSnapshot);
      }

      await restoreFromSnapshot(snapshot: snapshot, db: db);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[BACKUP_REPO_ERROR] restoreBackup failed: $e\n$st');
      }
      rethrow;
    } finally {
      _isRestoring = false;
    }
  }

  /// Fetches up to 3 rolling historical backup metadata snapshots from Firestore.
  Future<List<BackupHistoryEntry>> getHistoryMetas(String uid) async {
    final remote = _remoteDataSource;
    if (remote is BackupHistoryRemoteDataSource) {
      return (remote as BackupHistoryRemoteDataSource).getHistoryMetas(uid);
    }
    return const [];
  }

  /// Restores a specific rolling history slot (1..3) after saving a local pre-restore snapshot.
  Future<void> restoreFromHistorySlot({
    required String uid,
    required int slot,
    required BackupMeta historyMeta,
    required AppDatabase db,
  }) async {
    final remote = _remoteDataSource;
    if (remote is! BackupHistoryRemoteDataSource) {
      throw const BackupNotFoundException();
    }
    final historyRemote = remote as BackupHistoryRemoteDataSource;
    if (_isRestoring) return;
    _isRestoring = true;
    try {
      if (historyMeta.chunkCount == 0) {
        throw const BackupNotFoundException();
      }
      final chunks = await historyRemote.getHistoryChunks(uid, slot, historyMeta.chunkCount);
      if (chunks.length != historyMeta.chunkCount) {
        throw const CorruptedBackupException('Chunk count mismatch');
      }
      final snapshot = await compute(_isolateReassembleAndDecompress, (
        chunks: chunks,
        expectedHash: historyMeta.contentHash,
      ));
      if (await hasUserData(db)) {
        final localSnapshot = await exportSnapshot(db);
        await _preRestoreStorage.save(uid: uid, snapshot: localSnapshot);
      }
      await restoreFromSnapshot(snapshot: snapshot, db: db);
    } finally {
      _isRestoring = false;
    }
  }

  Future<bool> hasPreRestoreBackup(String uid) =>
      _preRestoreStorage.hasValidBackup(uid);

  Future<bool> undoLastRestore({
    required String uid,
    required AppDatabase db,
  }) async {
    if (_isRestoring) return false;
    _isRestoring = true;
    try {
      final snapshot = await _preRestoreStorage.load(uid);
      if (snapshot == null) return false;
      await restoreFromSnapshot(snapshot: snapshot, db: db);
      await _preRestoreStorage.clear(uid);
      return true;
    } finally {
      _isRestoring = false;
    }
  }

  @override
  Future<void> restoreFromSnapshot({
    required BackupSnapshot snapshot,
    required AppDatabase db,
  }) async {
    // 1. Check schemaVersion
    if (snapshot.schemaVersion > db.schemaVersion) {
      throw NewerSchemaVersionException(
        snapshotVersion: snapshot.schemaVersion,
        currentVersion: db.schemaVersion,
      );
    }

    // 2. Perform restore in ONE database transaction
    await db.transaction(() async {
      // Delete in topological dependency order (children first)
      await db.customStatement('DELETE FROM gamaeya_refunds;');
      await db.customStatement('DELETE FROM gamaeya_payments;');
      await db.customStatement('DELETE FROM gamaeyas;');
      await db.customStatement('DELETE FROM expected_income_receipt_parts;');
      await db.customStatement('DELETE FROM expected_income_receipts;');
      await db.customStatement('DELETE FROM expected_income_plans;');
      await db.customStatement('DELETE FROM debt_payments;');
      await db.customStatement('DELETE FROM debts;');
      await db.customStatement('DELETE FROM reminders;');
      await db.customStatement('DELETE FROM goal_savings;');
      await db.customStatement('DELETE FROM goals;');
      await db.customStatement('DELETE FROM month_budgets;');
      await db.customStatement('DELETE FROM user_rules;');
      await db.customStatement('DELETE FROM transactions;');
      await db.customStatement('DELETE FROM categories;');

      // Insert order (parents first)
      const insertOrder = [
        'categories',
        'month_budgets',
        'transactions',
        'user_rules',
        'goals',
        'goal_savings',
        'reminders',
        'debts',
        'debt_payments',
        'expected_income_plans',
        'expected_income_receipts',
        'expected_income_receipt_parts',
        'gamaeyas',
        'gamaeya_payments',
        'gamaeya_refunds',
      ];

      for (final tableName in insertOrder) {
        final rows = snapshot.tables[tableName] ?? [];
        if (rows.isEmpty) continue;

        // Inspect existing schema columns for this table
        final colInfo = await db
            .customSelect("PRAGMA table_info('$tableName');")
            .get();
        final existingCols =
            <String, ({bool notNull, String? dfltValue, bool isPk})>{};
        for (final row in colInfo) {
          final colName = row.data['name'] as String;
          final notNull = (row.data['notnull'] as num? ?? 0) == 1;
          final dflt = row.data['dflt_value'] as String?;
          final isPk = (row.data['pk'] as num? ?? 0) == 1;
          existingCols[colName] = (
            notNull: notNull,
            dfltValue: dflt,
            isPk: isPk,
          );
        }

        for (final row in rows) {
          // Check for missing required columns
          for (final entry in existingCols.entries) {
            final col = entry.key;
            final info = entry.value;
            if (info.notNull && info.dfltValue == null && !info.isPk) {
              if (!row.containsKey(col) || row[col] == null) {
                throw CorruptedBackupException(
                  'Missing required column $col in table $tableName',
                );
              }
            }
          }

          // Build parameterized query for columns present in existing schema
          final insertKeys = <String>[];
          final insertValues = <dynamic>[];

          for (final key in row.keys) {
            if (existingCols.containsKey(key)) {
              insertKeys.add(key);
              insertValues.add(row[key]);
            }
          }

          if (insertKeys.isNotEmpty) {
            final colNames = insertKeys.join(', ');
            final placeholders = List.filled(insertKeys.length, '?').join(', ');
            await db.customStatement(
              'INSERT INTO $tableName ($colNames) VALUES ($placeholders);',
              insertValues,
            );
          }
        }

        // Update sqlite_sequence so auto-generated ids continue after highest id
        final hasIdCol = existingCols.containsKey('id');
        if (hasIdCol) {
          final maxRow = await db
              .customSelect('SELECT MAX(id) AS m FROM $tableName;')
              .getSingle();
          final maxId = maxRow.data['m'] as int?;
          if (maxId != null) {
            try {
              await db.customStatement(
                'INSERT OR REPLACE INTO sqlite_sequence (name, seq) VALUES (?, ?);',
                [tableName, maxId],
              );
            } catch (_) {
              // sqlite_sequence might not be created yet if no autoincrement rows were inserted
            }
          }
        }
      }

      // Backfill legacy backups (before v13) that lack expected_income_receipt_parts
      if (!snapshot.tables.containsKey('expected_income_receipt_parts')) {
        await db.customStatement('''
          INSERT INTO expected_income_receipt_parts (receipt_id, amount, received_at, transaction_id)
          SELECT r.id, r.received_amount, COALESCE(r.received_at, r.due_date), r.transaction_id
          FROM expected_income_receipts r
          WHERE r.status = 'received'
            AND r.received_amount IS NOT NULL
            AND NOT EXISTS (
              SELECT 1 FROM expected_income_receipt_parts p
              WHERE p.receipt_id = r.id
            );
        ''');
      }
    });

    // 3. Notify Drift of table updates for all tables so reactive UI updates immediately
    db.notifyUpdates({
      TableUpdate.onTable(db.categories),
      TableUpdate.onTable(db.transactions),
      TableUpdate.onTable(db.userRules),
      TableUpdate.onTable(db.monthBudgets),
      TableUpdate.onTable(db.goals),
      TableUpdate.onTable(db.goalSavings),
      TableUpdate.onTable(db.reminders),
      TableUpdate.onTable(db.debts),
      TableUpdate.onTable(db.debtPayments),
      TableUpdate.onTable(db.expectedIncomePlans),
      TableUpdate.onTable(db.expectedIncomeReceipts),
      TableUpdate.onTable(db.expectedIncomeReceiptParts),
      TableUpdate.onTable(db.gamaeyas),
      TableUpdate.onTable(db.gamaeyaPayments),
    });

    // 4. Reschedule all reminders and debts notifications with existing notification code
    try {
      final reminderRows = await db
          .customSelect('SELECT * FROM reminders;')
          .get();
      final reminderItems = reminderRows.map((r) {
        final d = r.data;
        DateTime dueDate;
        final rawDue = d['due_date'];
        if (rawDue is int) {
          dueDate = DateTime.fromMillisecondsSinceEpoch(
            rawDue * 1000,
            isUtc: true,
          );
        } else if (rawDue is DateTime) {
          dueDate = rawDue;
        } else {
          dueDate = DateTime.now();
        }

        return ReminderItem(
          id: d['id'] as int,
          name: d['name'] as String,
          amount: d['amount'] as int,
          dueDate: dueDate,
          repeat: d['repeat'] as String? ?? 'once',
          leadDays: d['lead_days'] as int? ?? 2,
        );
      }).toList();
      await NotificationService.instance.rescheduleReminders(reminderItems);

      final debtRows = await db.customSelect('SELECT * FROM debts;').get();
      final paymentRows = await db
          .customSelect('SELECT * FROM debt_payments;')
          .get();

      final paymentsByDebt = <int, List<Map<String, dynamic>>>{};
      for (final p in paymentRows) {
        final dId = p.data['debt_id'] as int;
        paymentsByDebt.putIfAbsent(dId, () => []).add(p.data);
      }

      final debtItems = debtRows.map((dr) {
        final d = dr.data;
        final dId = d['id'] as int;
        final payments = paymentsByDebt[dId] ?? [];
        final paidAmount = payments.fold<int>(
          0,
          (sum, p) => sum + (p['amount'] as int? ?? 0),
        );

        DateTime? dueDate;
        final rawDue = d['due_date'];
        if (rawDue is int) {
          dueDate = DateTime.fromMillisecondsSinceEpoch(
            rawDue * 1000,
            isUtc: true,
          );
        } else if (rawDue is DateTime) {
          dueDate = rawDue;
        }

        DateTime createdAt;
        final rawCreated = d['created_at'];
        if (rawCreated is int) {
          createdAt = DateTime.fromMillisecondsSinceEpoch(
            rawCreated * 1000,
            isUtc: true,
          );
        } else if (rawCreated is DateTime) {
          createdAt = rawCreated;
        } else {
          createdAt = DateTime.now();
        }

        return DebtItem(
          id: dId,
          personName: d['person_name'] as String,
          direction: d['direction'] as String,
          totalAmount: d['total_amount'] as int,
          dueDate: dueDate,
          leadDays: d['lead_days'] as int? ?? 2,
          reminderEnabled: (d['reminder_enabled'] as num? ?? 0) == 1,
          archived: (d['archived'] as num? ?? 0) == 1,
          createdAt: createdAt,
          paidAmount: paidAmount,
          paymentsCount: payments.length,
        );
      }).toList();
      await NotificationService.instance.rescheduleDebts(debtItems);

      final planRows = await db
          .customSelect('SELECT * FROM expected_income_plans;')
          .get();
      final receiptRows = await db
          .customSelect('SELECT * FROM expected_income_receipts;')
          .get();
      final partRows = await db
          .customSelect('SELECT * FROM expected_income_receipt_parts;')
          .get();

      DateTime parseDbDate(dynamic raw, {DateTime? fallback}) {
        if (raw is int) {
          return DateTime.fromMillisecondsSinceEpoch(raw * 1000, isUtc: true);
        }
        if (raw is DateTime) {
          return raw.toUtc();
        }
        if (raw is String) {
          return DateTime.tryParse(raw)?.toUtc() ??
              (fallback ?? DateTime.now().toUtc());
        }
        return fallback ?? DateTime.now().toUtc();
      }

      final planItems = planRows.map((pr) {
        final d = pr.data;
        final rawDeleted = d['deleted_at'];
        return ExpectedIncomePlan(
          id: d['id'] as int,
          name: d['name'] as String,
          amount: d['amount'] as int,
          frequency: ExpectedIncomeFrequency.fromString(
            d['frequency'] as String? ?? 'monthly',
          ),
          firstDueDate: parseDbDate(d['first_due_date']),
          reminderEnabled: (d['reminder_enabled'] as num? ?? 0) == 1,
          reminderOffsetDays: d['reminder_offset_days'] as int? ?? 0,
          createdAt: parseDbDate(d['created_at']),
          deletedAt: rawDeleted != null ? parseDbDate(rawDeleted) : null,
        );
      }).toList();

      final partsByReceipt = <int, List<ExpectedIncomeReceiptPart>>{};
      for (final pr in partRows) {
        final pd = pr.data;
        final receiptId = pd['receipt_id'] as int;
        partsByReceipt.putIfAbsent(receiptId, () => []).add(
              ExpectedIncomeReceiptPart(
                id: pd['id'] as int,
                receiptId: receiptId,
                amount: pd['amount'] as int,
                receivedAt: parseDbDate(pd['received_at']),
                transactionId: pd['transaction_id'] as int?,
              ),
            );
      }

      final receiptItems = receiptRows.map((rr) {
        final d = rr.data;
        final receiptId = d['id'] as int;
        final rawReceivedAt = d['received_at'];
        final rawNextDue = d['next_due_date'];
        return ExpectedIncomeReceipt(
          id: receiptId,
          planId: d['plan_id'] as int,
          dueDate: parseDbDate(d['due_date']),
          status: d['status'] as String,
          receivedAmount: d['received_amount'] as int?,
          receivedAt: rawReceivedAt != null ? parseDbDate(rawReceivedAt) : null,
          transactionId: d['transaction_id'] as int?,
          nextDueDate: rawNextDue != null ? parseDbDate(rawNextDue) : null,
          parts: partsByReceipt[receiptId] ?? const [],
        );
      }).toList();

      await NotificationService.instance.rescheduleExpectedIncomes(
        planItems,
        receiptItems,
      );
    } catch (_) {
      // Notification rescheduling error should not prevent restore completion
    }
  }

  @override
  Future<void> deleteCloudBackup(String uid) async {
    if (_isRestoring) {
      if (kDebugMode) {
        debugPrint(
          '[BACKUP_REPO] Skipping deleteCloudBackup while restore is running.',
        );
      }
      return;
    }
    await _remoteDataSource.deleteBackup(uid);
  }

  @override
  Future<void> deleteCloudBackupStrict(String uid) async {
    await _remoteDataSource.deleteBackupStrict(uid);
  }

  @override
  Future<bool> cleanupLegacyMeta(String uid) async {
    try {
      return await _remoteDataSource
          .cleanupLegacyMeta(uid)
          .timeout(const Duration(seconds: 8), onTimeout: () => false);
    } catch (_) {
      // Silent on failure
      return false;
    }
  }
}
