import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/connection/account_database_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/baqy_logo.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../domain/exceptions/auth_exceptions.dart';
import '../../domain/models/account_status.dart';
import '../providers/auth_providers.dart';
import '../widgets/account_status_dialog.dart';
import '../widgets/key_recovery_dialog.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  Future<void> _handleGoogleSignIn(BuildContext context, WidgetRef ref) async {
    final success =
        await ref.read(authControllerProvider.notifier).signInWithGoogle();

    if (!context.mounted) return;

    if (success) {
      appAuthNotifier.notifyAuthChanged();
      appRouter.go('/main');
    } else {
      final authState = ref.read(authControllerProvider);
      if (authState.hasError) {
        final error = authState.error;
        if (kDebugMode) {
          debugPrint('[SIGN_IN_SCREEN] error: $error\n${authState.stackTrace}');
        }
        if (error is AccountDisabledException) {
          await AccountStatusDialog.show(
            context,
            status: AccountStatus.disabled,
            customReason: error.message,
            userEmail: error.email,
            buttonText: 'حسناً',
            showContactOptions: true,
          );
          return;
        } else if (error is AccountDeletedException) {
          await AccountStatusDialog.show(
            context,
            status: AccountStatus.deleted,
            customReason: error.message,
            userEmail: error.email,
            buttonText: 'حسناً',
            showContactOptions: true,
          );
          return;
        } else if (error is DatabaseKeyRecoveryException) {
          final restored = await KeyRecoveryDialog.show(
            context: context,
            onRestoreConfirmed: () async {
              AppDatabase? newDb;
              try {
                final dbManager = ref.read(accountDatabaseManagerProvider);
                newDb = await dbManager.restoreDatabaseAfterConfirmation(
                  error.accountId,
                );

                final backupRepo = ref.read(backupRepositoryProvider);
                final meta =
                    await backupRepo.getCloudBackupMeta(error.accountId);
                if (meta != null && meta.chunkCount > 0) {
                  await backupRepo.restoreBackup(
                    uid: error.accountId,
                    db: newDb,
                    remoteMeta: meta,
                  );
                }

                ref.read(activeDatabaseProvider.notifier).setDatabase(newDb);
                ref
                    .read(activeUserIdProvider.notifier)
                    .setUserId(error.accountId);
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
          if (restored && context.mounted) {
            appAuthNotifier.notifyAuthChanged();
            appRouter.go('/main');
          }
          return;
        }

        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            backgroundColor: const Color(0xFF2C2C2C),
            content: Text(
              l10n?.signInError ?? 'مقدرتش أسجّلك، جرّب تاني',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.white,
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Logo in dark green rounded box
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: AppColors.darkGreen,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: const Center(
                        child: BaqyLogo(
                          size: 56,
                          isSplash: false,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Welcome Title
                  Text(
                    l10n?.signInTitle ?? 'أهلاً بيك في Baqy',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: 32,
                      color: AppColors.text,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Subtitle
                  Text(
                    l10n?.signInSubtitle ?? 'سجّل دخولك وابدأ تتابع مصاريفك بصوتك',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w400,
                      fontSize: 16,
                      color: AppColors.secondaryText,
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Google Sign-In Button
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: isLoading
                          ? null
                          : () => _handleGoogleSignIn(context, ref),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        height: 58,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.grey.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                        ),
                        child: Center(
                          child: isLoading
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.3,
                                        color: AppColors.mainGreen,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      l10n?.signInLoading ??
                                          'جاري تسجيل الدخول...',
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  l10n?.signInWithGoogle ?? 'الدخول بحساب جوجل',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                    color: AppColors.text,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Author attribution and Privacy text at the bottom
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: Column(
                      children: [
                        Text(
                          l10n?.madeBy ?? 'صُنع بواسطة محمد إبراهيم',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n?.privacyLine ??
                              'بياناتك بتتحفظ على موبايلك إنت بس، ومفيش حد في الفريق يقدر يشوفها.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12,
                            color: AppColors.secondaryText,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isLoading)
            _SignInLoadingOverlay(
              title: l10n?.signInLoading ?? 'جاري تسجيل الدخول...',
              subtitle: l10n?.signInLoadingSubtitle ??
                  'جاري الاتصال وتجهيز حسابك...',
            ),
        ],
      ),
    );
  }
}

class _SignInLoadingOverlay extends StatefulWidget {
  const _SignInLoadingOverlay({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  State<_SignInLoadingOverlay> createState() => _SignInLoadingOverlayState();
}

class _SignInLoadingOverlayState extends State<_SignInLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.45),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32.0),
            padding: const EdgeInsets.symmetric(
              horizontal: 28.0,
              vertical: 26.0,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(24.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24.0,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 78.0,
                  height: 78.0,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const SizedBox(
                        width: 78.0,
                        height: 78.0,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.2,
                          color: AppColors.mainGreen,
                        ),
                      ),
                      ScaleTransition(
                        scale: Tween<double>(begin: 0.92, end: 1.05).animate(
                          CurvedAnimation(
                            parent: _controller,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: const BaqyLogo(
                          size: 46.0,
                          isSplash: false,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18.0),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w700,
                    fontSize: 17.0,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.0,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
