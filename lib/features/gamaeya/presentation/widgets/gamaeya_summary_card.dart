import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/gamaeya_item.dart';
import '../utils/gamaeya_format_helper.dart';

class GamaeyaSummaryCard extends StatelessWidget {
  const GamaeyaSummaryCard({
    super.key,
    required this.gamaeya,
    this.onTap,
    this.showPayoutAmount = false,
    this.onRecordRefund,
  });

  final GamaeyaItem gamaeya;
  final VoidCallback? onTap;
  final bool showPayoutAmount;
  final VoidCallback? onRecordRefund;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final paidText =
        GamaeyaFormatHelper.formatPlainInt(gamaeya.paidCount, isArabic: isArabic);
    final totalText = GamaeyaFormatHelper.formatPlainInt(
      gamaeya.totalMonths,
      isArabic: isArabic,
    );
    final remainingCountText = GamaeyaFormatHelper.formatPlainInt(
      gamaeya.remainingMonths,
      isArabic: isArabic,
    );
    final remainingToPayText = GamaeyaFormatHelper.formatAmount(
      gamaeya.remainingToPay,
      isArabic: isArabic,
    );
    final payoutMy = gamaeya.payoutMonthYear;
    final payoutMonthYearText = GamaeyaFormatHelper.formatMonthYear(
      payoutMy.year,
      payoutMy.month,
      l10n,
      isArabic: isArabic,
    );
    final endMy = gamaeya.endMonthYear;
    final endMonthYearText = GamaeyaFormatHelper.formatMonthYear(
      endMy.year,
      endMy.month,
      l10n,
      isArabic: isArabic,
    );
    final payoutAmountText = GamaeyaFormatHelper.formatAmount(
      gamaeya.payoutAmount,
      isArabic: isArabic,
    );

    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: AppColors.inputBorder.withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6.0),
                      decoration: BoxDecoration(
                        color: (gamaeya.isCancelled
                                ? AppColors.secondaryText
                                : const Color(0xFF2A9D8F))
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Icon(
                        Icons.groups_rounded,
                        size: 18.0,
                        color: gamaeya.isCancelled
                            ? AppColors.secondaryText
                            : const Color(0xFF2A9D8F),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: Text(
                        gamaeya.name,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 18.0,
                          fontWeight: FontWeight.bold,
                          color: gamaeya.isCancelled
                              ? AppColors.secondaryText
                              : AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (gamaeya.isCancelled)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryText.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: Text(
                    l10n?.gamaeyaCancelledBadge ?? 'ملغية',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                      color: AppColors.secondaryText,
                    ),
                  ),
                )
              else if (gamaeya.isFullySettled)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mainGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: Text(
                    l10n?.gamaeyaSettledBadge ?? 'اكتملت',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainGreen,
                    ),
                  ),
                )
              else if (gamaeya.isCompleted)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mainGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: Text(
                    l10n?.gamaeyaCompletedBadge ?? 'مكتملة',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            l10n?.gamaeyaPaidProgress(paidText, totalText) ??
                'دفعت $paidText من $totalText قسط',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 10.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.0),
            child: SizedBox(
              height: 8.0,
              child: LinearProgressIndicator(
                value: gamaeya.progress,
                backgroundColor: AppColors.progressTrack,
                valueColor: AlwaysStoppedAnimation<Color>(
                  gamaeya.isCancelled
                      ? AppColors.secondaryText
                      : const Color(0xFF4A7C59),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12.0),
          Wrap(
            spacing: 12.0,
            runSpacing: 6.0,
            children: [
              Text(
                l10n?.gamaeyaRemainingInstallments(remainingCountText) ??
                    'الأقساط المتبقية: $remainingCountText',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.0,
                  color: AppColors.secondaryText,
                ),
              ),
              Text(
                '•',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.0,
                  color: AppColors.secondaryText,
                ),
              ),
              Text(
                l10n?.gamaeyaRemainingToPay(remainingToPayText) ??
                    'المتبقي للدفع: $remainingToPayText جنيه',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.0,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Row(
            children: [
              const Icon(
                Icons.event_available_rounded,
                size: 16.0,
                color: AppColors.mainGreen,
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  l10n?.gamaeyaPayoutMonth(payoutMonthYearText) ??
                      'شهر القبض: $payoutMonthYearText',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Row(
            children: [
              Icon(
                Icons.flag_outlined,
                size: 16.0,
                color: AppColors.secondaryText,
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  l10n?.gamaeyaEndMonthSummary(endMonthYearText) ??
                      'النهاية: $endMonthYearText',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          if (showPayoutAmount) ...[
            const SizedBox(height: 6.0),
            Row(
              children: [
                const Icon(
                  Icons.payments_outlined,
                  size: 16.0,
                  color: AppColors.mainGreen,
                ),
                const SizedBox(width: 6.0),
                Expanded(
                  child: Text(
                    l10n?.gamaeyaPayoutAmountSummary(payoutAmountText) ??
                        'مبلغ القبض: $payoutAmountText جنيه',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (gamaeya.isCancelled) ...[
            const SizedBox(height: 10.0),
            Text(
              'ملغاة · دفعت ${GamaeyaFormatHelper.formatAmount(gamaeya.totalPaidAmount, isArabic: isArabic)} · رجع ${GamaeyaFormatHelper.formatAmount(gamaeya.totalRefundedAmount, isArabic: isArabic)}',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: AppColors.secondaryText,
              ),
            ),
            if (gamaeya.hasRefundableRemaining && onRecordRefund != null) ...[
              const SizedBox(height: 10.0),
              SizedBox(
                height: 40.0,
                child: OutlinedButton(
                  onPressed: onRecordRefund,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.mainGreen,
                    side: const BorderSide(
                      color: AppColors.mainGreen,
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: const Text(
                    'صاحب الجمعية رجّع فلوسي',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
          if (!gamaeya.isCancelled &&
              gamaeya.hasUnpaidInstallmentsAfterPayout) ...[
            const SizedBox(height: 10.0),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: AppColors.coinGold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(
                  color: AppColors.coinBronze.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16.0,
                    color: AppColors.coinBronze,
                  ),
                  const SizedBox(width: 6.0),
                  Expanded(
                    child: Text(
                      l10n?.gamaeyaUnpaidAfterPayoutNotice(
                            remainingCountText,
                            remainingToPayText,
                          ) ??
                          'لسه عليك $remainingCountText قسط ($remainingToPayText جنيه)',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.0),
      child: content,
    );
  }
}
