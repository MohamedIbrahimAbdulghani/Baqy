import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/connection/account_database_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/baqy_logo.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/domain/models/account_status.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/account_status_dialog.dart';
import '../../../auth/presentation/widgets/key_recovery_dialog.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  Future<void> _retryFirebaseInit() async {
    if (_isRetrying) return;
    setState(() {
      _isRetrying = true;
    });

    var succeeded = false;
    try {
      final initFirebase = ref.read(firebaseInitializerProvider);
      await initFirebase();
      succeeded = true;
    } catch (_) {
      if (kDebugMode) {
        debugPrint('[FIREBASE] Retry initialization failed');
      }
    }

    if (!mounted) return;

    setState(() {
      _isRetrying = false;
    });

    if (succeeded) {
      appAuthNotifier.attachAuthListener();
      ref.read(firebaseInitFailedProvider.notifier).setFailed(false);
      await _checkAuthAndNavigate(skipDelay: true);
    } else {
      ref.read(firebaseInitFailedProvider.notifier).setFailed(true);
    }
  }

  Future<void> _checkAuthAndNavigate({bool skipDelay = false}) async {
    if (ref.read(firebaseInitFailedProvider)) {
      return;
    }

    if (!skipDelay) {
      // Show splash for at least 1.5 seconds for instant branding feel
      await Future.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;
    }

    if (ref.read(firebaseInitFailedProvider)) {
      return;
    }

    final repo = ref.read(authRepositoryProvider);
    final user = repo.currentUser;

    if (user != null) {
      // First verify account status with Firebase
      final status = await repo.checkAccountStatus();
      if (!mounted) return;

      if (status == AccountStatus.disabled || status == AccountStatus.deleted) {
        if (mounted) {
          // Show pop-up FIRST on the splash screen
          await AccountStatusDialog.show(
            context,
            status: status,
            buttonText: 'تسجيل الخروج',
            onDismissed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              ref.read(hasAutoOpenedBudgetForMonthProvider.notifier).reset();
              if (mounted) {
                context.go('/sign-in');
              }
            },
          );
        }
        return;
      }

      // User is already signed in and active: initialize account database and go straight to app
      try {
        final dbManager = ref.read(accountDatabaseManagerProvider);
        final db = await dbManager.openDatabaseForAccount(user.uid);
        ref.read(activeDatabaseProvider.notifier).setDatabase(db);
        ref.read(activeUserIdProvider.notifier).setUserId(user.uid);
      } on DatabaseKeyRecoveryException catch (e) {
        if (mounted) {
          final restored = await KeyRecoveryDialog.show(
            context: context,
            onRestoreConfirmed: () async {
              AppDatabase? newDb;
              try {
                final dbManager = ref.read(accountDatabaseManagerProvider);
                newDb = await dbManager.restoreDatabaseAfterConfirmation(
                  e.accountId,
                );

                final backupRepo = ref.read(backupRepositoryProvider);
                final meta = await backupRepo.getCloudBackupMeta(e.accountId);
                if (meta != null && meta.chunkCount > 0) {
                  await backupRepo.restoreBackup(
                    uid: e.accountId,
                    db: newDb,
                    remoteMeta: meta,
                  );
                }

                ref.read(activeDatabaseProvider.notifier).setDatabase(newDb);
                ref.read(activeUserIdProvider.notifier).setUserId(e.accountId);
              } catch (_) {
                await newDb?.close();
                if (kDebugMode) {
                  debugPrint('[KEY_RECOVERY_ERROR] Restore failed');
                }
                rethrow;
              }
            },
            onLater: () async {
              try {
                await ref.read(authControllerProvider.notifier).signOut();
              } catch (_) {}
            },
          );
          if (!mounted) return;
          if (restored) {
            context.go('/main');
          } else {
            context.go('/sign-in');
          }
        }
        return;
      } catch (e, stack) {
        if (kDebugMode) {
          debugPrint('[AUTH_ERROR] SplashScreen failed to open account DB: $e\n$stack');
        }
      }

      if (mounted) {
        context.go('/main');
      }
    } else {
      if (mounted) {
        context.go('/sign-in');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firebaseInitFailed = ref.watch(firebaseInitFailedProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.lightDarkGreen,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const BaqyLogo(
                size: 100,
                isSplash: true,
              ),
              const SizedBox(height: 28),
              const Text(
                'باقي',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 44,
                  color: AppColors.lightBackground,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'BAQY',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: AppColors.categoryTransport,
                  letterSpacing: 6,
                ),
              ),
              if (firebaseInitFailed) ...[
                const SizedBox(height: 32),
                Text(
                  l10n?.firebaseInitError ??
                      'في مشكلة في الاتصال بالخدمة، حاول تاني',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: AppColors.lightBackground,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _isRetrying ? null : _retryFirebaseInit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lightBackground,
                    foregroundColor: AppColors.lightDarkGreen,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isRetrying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.lightDarkGreen,
                          ),
                        )
                      : Text(
                          l10n?.firebaseInitRetryButton ?? 'حاول تاني',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
