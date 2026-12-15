import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/voice_limits.dart';
import '../../../../core/database/connection/account_database_manager.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/widget_recording_service.dart';
import '../../../backup/data/services/pre_restore_snapshot_storage.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';

class LocalDataWiper {
  LocalDataWiper({
    required this._databaseManager,
    FlutterSecureStorage? secureStorage,
    NotificationService? notificationService,
    Future<SharedPreferences> Function()? prefsProvider,
    Future<Directory> Function()? tempDirProvider,
    Future<void> Function()? clearWidgetPendingAudio,
    Future<void> Function()? clearWidgetVoiceLimit,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _notificationService =
            notificationService ?? NotificationService.instance,
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
        _tempDirProvider = tempDirProvider ?? getTemporaryDirectory,
        _clearWidgetPendingAudio = clearWidgetPendingAudio ??
            WidgetRecordingService.clearWidgetPendingAudio,
        _clearWidgetVoiceLimit = clearWidgetVoiceLimit ??
            (() => WidgetRecordingService.syncVoiceDailyLimit(
                  cairoDate: '',
                  count: 0,
                  limit: dailyVoiceLimit,
                ));

  final AccountDatabaseManager _databaseManager;
  final FlutterSecureStorage _secureStorage;
  final NotificationService _notificationService;
  final Future<SharedPreferences> Function() _prefsProvider;
  final Future<Directory> Function() _tempDirProvider;
  final Future<void> Function() _clearWidgetPendingAudio;
  final Future<void> Function() _clearWidgetVoiceLimit;

  Future<void> wipeAll() async {
    // 1. Delete encrypted database files
    try {
      await _databaseManager.deleteAllLocalDatabases();
    } catch (_) {}

    // 2. Delete all FlutterSecureStorage entries (PIN hash, salt, attempts, lockout, DB keys)
    try {
      await _secureStorage.deleteAll();
    } catch (_) {}

    // 3. Clear all SharedPreferences
    try {
      final prefs = await _prefsProvider();
      await prefs.clear();
    } catch (_) {}

    // 4. Cancel all scheduled local notifications
    try {
      await _notificationService.cancelAllNotifications();
    } catch (_) {}

    // 5. Clear home-screen widget data
    try {
      await _clearWidgetPendingAudio();
      await _clearWidgetVoiceLimit();
    } catch (_) {}

    // 6. Delete recorded audio temp files, pointer file, and pre-restore backups
    try {
      await PreRestoreSnapshotStorage.clearAllFiles();
      await PendingRecordingStorage.clear();
      final tempDir = await _tempDirProvider();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list()) {
          if (entity is File) {
            final name = p.basename(entity.path);
            if (name == 'baqy_pending_audio_path.txt' ||
                ((name.startsWith('baqy_voice_') ||
                        name.startsWith('baqy_widget_rec_')) &&
                    name.endsWith('.m4a'))) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}
  }
}
