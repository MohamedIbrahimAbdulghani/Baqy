import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/connection/account_database_manager.dart';
import '../../../../core/network/network_checker.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/widget_recording_service.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/services/local_data_wiper.dart';
import '../../domain/models/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/delete_account_usecase.dart';

class FirebaseInitFailedNotifier extends Notifier<bool> {
  FirebaseInitFailedNotifier({this.initialFailed});

  final bool? initialFailed;

  @override
  bool build() => initialFailed ?? Firebase.apps.isEmpty;

  void setFailed(bool failed) => state = failed;
}

final firebaseInitFailedProvider =
    NotifierProvider<FirebaseInitFailedNotifier, bool>(
      FirebaseInitFailedNotifier.new,
    );

final firebaseInitializerProvider = Provider<Future<void> Function()>((ref) {
  return () => Firebase.initializeApp();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

final authStateChangesProvider = StreamProvider<AuthUser?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges;
});

final currentUserProvider = Provider<AuthUser?>((ref) {
  final authAsync = ref.watch(authStateChangesProvider);
  return authAsync.value ?? ref.watch(authRepositoryProvider).currentUser;
});

final accountDatabaseManagerProvider = Provider<AccountDatabaseManager>((ref) {
  return AccountDatabaseManager();
});

class ActiveDatabaseNotifier extends Notifier<AppDatabase?> {
  @override
  AppDatabase? build() => null;

  void setDatabase(AppDatabase? db) => state = db;
}

final activeDatabaseProvider =
    NotifierProvider<ActiveDatabaseNotifier, AppDatabase?>(
      ActiveDatabaseNotifier.new,
    );

class ActiveUserIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    final user = ref.watch(currentUserProvider);
    return user?.uid;
  }

  void setUserId(String? id) => state = id;
}

final activeUserIdProvider = NotifierProvider<ActiveUserIdNotifier, String?>(
  ActiveUserIdNotifier.new,
);

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> signInWithGoogle() async {
    isSigningIn = true;
    isAccountSuspended = false;
    isCheckingAccountSecurity = false;
    try {
      state = const AsyncValue.loading();
      state = await AsyncValue.guard(() async {
        final repo = ref.read(authRepositoryProvider);
        final user = await repo.signInWithGoogle();
        if (user == null) {
          return;
        }

        final dbManager = ref.read(accountDatabaseManagerProvider);
        final db = await dbManager.openDatabaseForAccount(user.uid);

        final oldDb = ref.read(activeDatabaseProvider);
        if (oldDb != null && oldDb != db) {
          await oldDb.close();
        }

        ref.read(activeDatabaseProvider.notifier).setDatabase(db);
        ref.read(activeUserIdProvider.notifier).setUserId(user.uid);
      });

      if (state.hasError) {
        return false;
      }
      return ref.read(activeUserIdProvider) != null;
    } finally {
      isSigningIn = false;
    }
  }

  Future<void> signOut() async {
    isSigningOut = true;
    isAccountSuspended = false;
    isCheckingAccountSecurity = false;
    try {
      final repo = ref.read(authRepositoryProvider);
      final signingOutUid =
          ref.read(activeUserIdProvider) ?? repo.currentUser?.uid;
      final currentDb = ref.read(activeDatabaseProvider);
      ref.read(activeDatabaseProvider.notifier).setDatabase(null);
      ref.read(activeUserIdProvider.notifier).setUserId(null);

      await repo.signOut();
      if (currentDb != null) {
        await currentDb.close();
      }

      try {
        final prefs = await SharedPreferences.getInstance();
        await clearAccountScopedPrefsOnSignOut(prefs, signingOutUid);
      } catch (_) {}

      await WidgetRecordingService.clearWidgetPendingAudio();
    } finally {
      isSigningOut = false;
    }
  }

  Future<void> initializeForCurrentUser() async {
    final repo = ref.read(authRepositoryProvider);
    final user = repo.currentUser;
    if (user != null) {
      final dbManager = ref.read(accountDatabaseManagerProvider);
      final db = await dbManager.openDatabaseForAccount(user.uid);
      ref.read(activeDatabaseProvider.notifier).setDatabase(db);
      ref.read(activeUserIdProvider.notifier).setUserId(user.uid);
    }
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

final localDataWiperProvider = Provider<LocalDataWiper>((ref) {
  final dbManager = ref.watch(accountDatabaseManagerProvider);
  return LocalDataWiper(databaseManager: dbManager);
});

final deleteAccountUseCaseProvider = Provider<DeleteAccountUseCase>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final backupRepo = ref.watch(backupRepositoryProvider);
  final wiper = ref.watch(localDataWiperProvider);
  return DeleteAccountUseCase(
    authRepository: authRepo,
    backupRepository: backupRepo,
    isOnline: NetworkChecker.isOnline,
    stopAutoBackupAndCloseDb: () async {
      // Stop cloud auto-backup listener BEFORE deleting any local data
      try {
        ref.read(backupSyncControllerProvider)?.dispose();
      } catch (_) {}
      final currentDb = ref.read(activeDatabaseProvider);
      ref.read(activeDatabaseProvider.notifier).setDatabase(null);
      if (currentDb != null) {
        try {
          await currentDb.close();
        } catch (_) {}
      }
    },
    wipeLocalData: wiper.wipeAll,
  );
});

/// Clears account-scoped sync/backup preferences and widget/shortcut settings
/// on sign-out. Leaves global device settings (including app lock/PIN),
/// encrypted database files/keys, and cloud backups untouched.
Future<void> clearAccountScopedPrefsOnSignOut(
  SharedPreferences prefs,
  String? uid,
) async {
  final keysToRemove = <String>{};

  if (uid != null && uid.isNotEmpty) {
    keysToRemove.addAll([
      'backup_last_upload_time_$uid',
      'backup_last_content_hash_$uid',
      'backup_daily_date_$uid',
      'backup_daily_count_$uid',
      'backup_has_unsynced_local_changes_$uid',
      'backup_start_fresh_$uid',
      'meta_cleaned_legacy_fields_$uid',
    ]);
  }

  for (final key in prefs.getKeys()) {
    if (uid != null &&
        uid.isNotEmpty &&
        (key.startsWith('backup_') || key.startsWith('meta_cleaned_')) &&
        key.endsWith('_$uid')) {
      keysToRemove.add(key);
    } else if (key.startsWith('widget_') ||
        key.startsWith('shortcut_') ||
        key.startsWith('baqy_widget_') ||
        key.startsWith('pending_widget_') ||
        key.startsWith('pending_voice_')) {
      keysToRemove.add(key);
    }
  }

  for (final key in keysToRemove) {
    await prefs.remove(key);
  }
}
