import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/widgets/smooth_confirm_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../data/datasources/backup_remote_data_source.dart';
import '../../data/repositories/backup_repository_impl.dart';
import '../../domain/exceptions/backup_exceptions.dart';
import '../../domain/repositories/backup_repository.dart';
import '../providers/backup_providers.dart';
import 'restore_prompt_dialog.dart';

class BackupSettingsCard extends ConsumerStatefulWidget {
  const BackupSettingsCard({super.key});

  @override
  ConsumerState<BackupSettingsCard> createState() => _BackupSettingsCardState();
}

class _BackupSettingsCardState extends ConsumerState<BackupSettingsCard> {
  bool _isSaving = false;
  bool _isRestoring = false;
  bool _hasPreRestore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPreRestoreFlag());
  }

  Future<void> _refreshPreRestoreFlag() async {
    try {
      final user = ref.read(currentUserProvider);
      final repo = ref.read(backupRepositoryProvider);
      if (user == null || repo is! BackupRepositoryImpl) return;
      final hasBackup = await repo.hasPreRestoreBackup(user.uid);
      if (mounted) {
        setState(() => _hasPreRestore = hasBackup);
      }
    } catch (_) {}
  }

  void _showSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: const Color(0xFF2C2C2C),
        content: Text(
          message,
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

  Future<void> _handleSaveNow() async {
    final l10n = AppLocalizations.of(context);
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final uid = user.uid;
    final db = ref.read(appDatabaseProvider);
    final repo = ref.read(backupRepositoryProvider);

    setState(() => _isSaving = true);
    try {
      final hasData = await repo.hasUserData(db);
      final hasCloud = await repo.hasCloudBackup(uid);
      if (!hasData && hasCloud) {
        _showSnackbar(
          l10n?.backupSaveFailed ?? 'مقدرتش أحفظ النسخة، جرّب تاني',
        );
        return;
      }

      final meta = await repo.uploadBackup(uid: uid, db: db);
      ref.read(lastBackupTimeProvider.notifier).update(meta.updatedAt);
      final syncCtrl = ref.read(backupSyncControllerProvider);
      if (syncCtrl != null) {
        await syncCtrl.setHasUnsyncedLocalChanges(false);
      }
      _showSnackbar(
        l10n?.backupSavedSuccess ?? 'تم حفظ النسخة',
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[BACKUP_SETTINGS_ERROR] _handleSaveNow failed: $e\n$st');
      }
      _showSnackbar(
        l10n?.backupSaveFailed ?? 'مقدرتش أحفظ النسخة، جرّب تاني',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleRestore() async {
    final l10n = AppLocalizations.of(context);
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final uid = user.uid;
    final db = ref.read(appDatabaseProvider);
    final repo = ref.read(backupRepositoryProvider);

    final syncCtrl = ref.read(backupSyncControllerProvider);
    final hasUnsynced = syncCtrl?.hasUnsyncedLocalChanges ?? false;

    // Ask confirmation dialog first (stronger warning if unsynced local changes exist)
    final confirmed = await SmoothConfirmDialog.show(
      context: context,
      title: l10n?.backupManualRestoreTitle ?? 'استرجاع النسخة؟',
      message: hasUnsynced
          ? 'تحذير: عندك تعديلات جديدة على الموبايل ده لسه ماترفعتش للسحابة! لو استرجعت دلوقتي هتتبدّل بنسخة السحابة (وهنحتفظلك بنسخة مؤقتة للتراجع خلال ٢٤ ساعة).'
          : (l10n?.backupManualRestoreBody ??
              'اللي على الموبايل ده هيتبدّل بآخر نسخة محفوظة على حسابك.'),
      confirmText: l10n?.backupRestore ?? 'استرجاع',
      cancelText: l10n?.cancel ?? 'إلغاء',
      isDestructive: hasUnsynced,
      icon: hasUnsynced ? Icons.warning_amber_rounded : Icons.cloud_download_rounded,
      iconColor: hasUnsynced ? Colors.amber.shade700 : AppColors.mainGreen,
    );

    if (confirmed != true || !mounted) return;

    // Check if cloud backup exists
    setState(() => _isRestoring = true);
    final backupMeta = await repo.getCloudBackupMeta(uid);
    if (backupMeta == null || backupMeta.chunkCount == 0) {
      if (mounted) setState(() => _isRestoring = false);
      _showSnackbar(
        l10n?.backupNotFound ?? 'مفيش نسخة محفوظة',
      );
      return;
    }

    if (!mounted) return;
    RestorePromptDialog.showLoading(context);

    try {
      await repo.restoreBackup(uid: uid, db: db);
      ref.read(lastBackupTimeProvider.notifier).update(backupMeta.updatedAt);
      await _refreshPreRestoreFlag();
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss loading
        _showSnackbar(
          l10n?.backupRestoreSuccess ?? 'تم استرجاع بياناتك',
        );
      }
    } on NewerSchemaVersionException {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss loading
        _showSnackbar(
          l10n?.backupNewerVersionError ?? 'النسخة دي من إصدار أحدث، حدّث التطبيق',
        );
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[BACKUP_SETTINGS_RESTORE_ERROR] $e\n$st');
      }
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss loading
        _showSnackbar(
          l10n?.backupRestoreFailed ?? 'مقدرتش أسترجع بياناتك، جرّب تاني',
        );
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _handleUndoLastRestore() async {
    final user = ref.read(currentUserProvider);
    final repo = ref.read(backupRepositoryProvider);
    if (user == null || repo is! BackupRepositoryImpl) return;

    final confirmed = await SmoothConfirmDialog.show(
      context: context,
      title: 'تراجع عن آخر استرجاع؟',
      message: 'هترجع البيانات اللي كانت على الموبايل ده قبل ما تعمل استرجاع.',
      confirmText: 'تراجع واسترجاع',
      cancelText: AppLocalizations.of(context)?.cancel ?? 'إلغاء',
      isDestructive: false,
      icon: Icons.undo_rounded,
      iconColor: AppColors.mainGreen,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isRestoring = true);
    try {
      final restored = await repo.undoLastRestore(
        uid: user.uid,
        db: ref.read(appDatabaseProvider),
      );
      await _refreshPreRestoreFlag();
      if (restored) {
        final syncCtrl = ref.read(backupSyncControllerProvider);
        if (syncCtrl != null) {
          await syncCtrl.setHasUnsyncedLocalChanges(true);
        }
        _showSnackbar('تم الرجوع للبيانات السابقة على الموبايل');
      } else {
        _showSnackbar('مفيش نسخة تراجع متاحة');
      }
    } catch (_) {
      _showSnackbar('تعذر التراجع عن الاسترجاع');
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _handleShowHistory() async {
    final user = ref.read(currentUserProvider);
    final repo = ref.read(backupRepositoryProvider);
    if (user == null || repo is! BackupRepositoryImpl) return;

    setState(() => _isRestoring = true);
    List<BackupHistoryEntry> entries = const [];
    try {
      entries = await repo.getHistoryMetas(user.uid);
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
    if (!mounted) return;

    if (entries.isEmpty) {
      _showSnackbar('مفيش نسخ سابقة محفوظة لسه');
      return;
    }

    final selected = await showDialog<BackupHistoryEntry>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: AppColors.card,
        title: const Text(
          'النسخ السابقة على السحابة',
          style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded, color: AppColors.mainGreen),
                  title: Text(
                    ArabicDateHelper.formatDateTime(entry.meta.updatedAt),
                    style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'العمليات: ${entry.meta.tableCounts['transactions'] ?? 0} | الديون: ${entry.meta.tableCounts['debts'] ?? 0} | الأهداف: ${entry.meta.tableCounts['goals'] ?? 0}',
                    style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 12),
                  ),
                  onTap: () => Navigator.of(ctx).pop(entry),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              AppLocalizations.of(ctx)?.cancel ?? 'إلغاء',
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
          ),
        ],
      ),
    );

    if (selected == null || !mounted) return;

    final confirmed = await SmoothConfirmDialog.show(
      context: context,
      title: 'استرجاع النسخة دي؟',
      message: 'تاريخ النسخة: ${ArabicDateHelper.formatDateTime(selected.meta.updatedAt)}\nوهنحتفظلك بنسخة مؤقتة للتراجع خلال ٢٤ ساعة.',
      confirmText: 'استرجاع',
      cancelText: AppLocalizations.of(context)?.cancel ?? 'إلغاء',
      isDestructive: false,
      icon: Icons.history_rounded,
      iconColor: AppColors.mainGreen,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isRestoring = true);
    RestorePromptDialog.showLoading(context);
    try {
      await repo.restoreFromHistorySlot(
        uid: user.uid,
        slot: selected.slot,
        historyMeta: selected.meta,
        db: ref.read(appDatabaseProvider),
      );
      ref.read(lastBackupTimeProvider.notifier).update(selected.meta.updatedAt);
      await _refreshPreRestoreFlag();
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _showSnackbar('تم استرجاع النسخة السابقة بنجاح');
      }
    } catch (_) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _showSnackbar('مقدرتش أسترجع النسخة السابقة، جرّب تاني');
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lastTime = ref.watch(lastBackupTimeProvider);
    final syncCtrl = ref.watch(backupSyncControllerProvider);
    BackupRepository? repo;
    try {
      repo = ref.watch(backupRepositoryProvider);
    } catch (_) {}

    final String statusLine;
    if (lastTime != null) {
      final formatted = ArabicDateHelper.formatDateTime(lastTime);
      statusLine = l10n?.backupLastBackup(formatted) ?? 'آخر نسخة: $formatted';
    } else {
      statusLine = l10n?.backupNoBackupYet ?? 'لسه مفيش نسخة';
    }

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n?.backupCardTitle ?? 'النسخة الاحتياطية',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const Icon(
                Icons.cloud_sync_outlined,
                color: AppColors.mainGreen,
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            statusLine,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13,
              color: AppColors.secondaryText,
            ),
          ),
          if (syncCtrl != null)
            ValueListenableBuilder<bool>(
              valueListenable: syncCtrl.unsyncedChangesNotifier,
              builder: (context, hasUnsynced, _) {
                if (!hasUnsynced && lastTime == null) {
                  return const SizedBox.shrink();
                }
                final bgColor = hasUnsynced
                    ? Colors.amber.withValues(alpha: 0.14)
                    : AppColors.mainGreen.withValues(alpha: 0.12);
                final textColor = hasUnsynced
                    ? Colors.amber.shade900
                    : AppColors.mainGreen;
                final text = hasUnsynced
                    ? 'عندك تعديلات لسه ماترفعتش — اضغط احفظ دلوقتي'
                    : 'كل بياناتك مرفوعة ومحمية ✓';
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Save Now Button
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton(
                    onPressed: _isSaving || _isRestoring
                        ? null
                        : () => _handleSaveNow(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.mainGreen, width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.mainGreen,
                            ),
                          )
                        : Text(
                            l10n?.backupSaveNow ?? 'احفظ دلوقتي',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mainGreen,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Restore Button
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    onPressed: _isSaving || _isRestoring
                        ? null
                        : () => _handleRestore(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: _isRestoring
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n?.backupRestore ?? 'استرجاع',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
          if (repo is BackupRepositoryImpl) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: _isSaving || _isRestoring ? null : _handleShowHistory,
                    icon: const Icon(Icons.history_rounded, size: 17, color: AppColors.mainGreen),
                    label: const Text(
                      'النسخ السابقة',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mainGreen,
                      ),
                    ),
                  ),
                ),
                if (_hasPreRestore)
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _isSaving || _isRestoring ? null : _handleUndoLastRestore,
                      icon: Icon(Icons.undo_rounded, size: 17, color: Colors.amber.shade800),
                      label: Text(
                        'تراجع عن الاسترجاع',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
