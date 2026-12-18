import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/baqy_refresh.dart';
import '../../../../core/widgets/empty_state_welcome_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../providers/gamaeya_providers.dart';
import 'gamaeya_refund_sheet.dart';
import 'gamaeya_summary_card.dart';

class GamaeyaView extends ConsumerWidget {
  const GamaeyaView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final gamaeyasAsync = ref.watch(gamaeyasStreamProvider);

    return BaqyRefresh(
      onRefresh: () async {
        ref.invalidate(databaseChangesProvider);
        ref.invalidate(gamaeyasStreamProvider);
      },
      child: gamaeyasAsync.when(
        data: (gamaeyas) {
          if (gamaeyas.isEmpty) {
            return LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        20.0,
                        8.0,
                        20.0,
                        AppDimensions.tabContentBottomPadding,
                      ),
                      child: EmptyStateWelcomeCard(
                        icon: Icons.groups_rounded,
                        title: l10n?.gamaeyaEmptyTitle ?? 'لسه مفيش جمعيات',
                        subtitle: l10n?.gamaeyaEmptySubtitle ??
                            'سجّل جمعياتك هنا عشان تتابع أقساطها وميعاد القبض بسهولة.',
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final activeGamaeyas =
              gamaeyas.where((g) => !g.isCancelled).toList();
          final cancelledGamaeyas =
              gamaeyas.where((g) => g.isCancelled).toList();
          final collapseCancelled =
              activeGamaeyas.isNotEmpty && gamaeyas.length > 3;

          final displayedItems =
              collapseCancelled ? activeGamaeyas : [...activeGamaeyas, ...cancelledGamaeyas];

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 20.0,
              right: 20.0,
              top: 4.0,
              bottom: AppDimensions.tabContentBottomPadding,
            ),
            children: [
              for (int i = 0; i < displayedItems.length; i++) ...[
                if (i > 0) const SizedBox(height: 12.0),
                GamaeyaSummaryCard(
                  gamaeya: displayedItems[i],
                  onTap: () => context.push(
                    '/gamaeya-details',
                    extra: displayedItems[i].id,
                  ),
                  onRecordRefund: displayedItems[i].hasRefundableRemaining
                      ? () => GamaeyaRefundDialogs.recordLaterRefund(
                            context: context,
                            ref: ref,
                            gamaeya: displayedItems[i],
                          )
                      : null,
                ),
              ],
              if (collapseCancelled && cancelledGamaeyas.isNotEmpty) ...[
                const SizedBox(height: 16.0),
                Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    initiallyExpanded: false,
                    tilePadding: const EdgeInsets.symmetric(horizontal: 8.0),
                    childrenPadding: const EdgeInsets.only(top: 6.0),
                    title: Text(
                      l10n?.gamaeyaCancelledBadge ?? 'ملغية',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    children: [
                      for (int i = 0; i < cancelledGamaeyas.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12.0),
                        GamaeyaSummaryCard(
                          gamaeya: cancelledGamaeyas[i],
                          onTap: () => context.push(
                            '/gamaeya-details',
                            extra: cancelledGamaeyas[i].id,
                          ),
                          onRecordRefund: cancelledGamaeyas[i]
                                  .hasRefundableRemaining
                              ? () => GamaeyaRefundDialogs.recordLaterRefund(
                                    context: context,
                                    ref: ref,
                                    gamaeya: cancelledGamaeyas[i],
                                  )
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.mainGreen),
        ),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}
