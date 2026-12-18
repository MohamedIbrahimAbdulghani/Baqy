import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/baqy_refresh.dart';
import '../../../../core/widgets/empty_state_welcome_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../expected_income/presentation/providers/expected_income_providers.dart';
import '../../../expected_income/presentation/widgets/appointments_section_switch.dart';
import '../../../expected_income/presentation/widgets/expected_income_view.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../../gamaeya/presentation/widgets/gamaeya_view.dart';
import '../../../reminders/presentation/providers/reminder_providers.dart';
import '../../../reminders/presentation/widgets/reminder_card.dart';

/// The "المواعيد" (Appointments / Reminders & Expected Income) tab screen.
class AppointmentsTab extends ConsumerWidget {
  const AppointmentsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final section = ref.watch(appointmentsSectionProvider);
    final remindersAsync = ref.watch(remindersStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Title "المواعيد"
              Padding(
                padding: const EdgeInsets.only(
                  left: 20.0,
                  right: 20.0,
                  top: 20.0,
                  bottom: 12.0,
                ),
                child: Text(
                  l10n?.tabAppointments ?? 'المواعيد',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 26.0,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
              ),

              // Three-option switch: "اشتراكات | دخل متوقع | جمعيات"
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: AppointmentsSectionSwitch(
                  selected: section,
                  subscriptionsLabel:
                      l10n?.expectedIncomeSwitchSubscriptions ?? 'اشتراكات',
                  expectedIncomeLabel:
                      l10n?.expectedIncomeSwitchExpectedIncome ?? 'دخل متوقع',
                  gamaeyaLabel: l10n?.gamaeyaTitle ?? 'جمعيات',
                  onChanged: (next) {
                    ref.read(appointmentsSectionProvider.notifier).select(next);
                  },
                ),
              ),
              const SizedBox(height: 14.0),

              if (section == AppointmentsSection.expectedIncome)
                const Expanded(child: ExpectedIncomeView())
              else if (section == AppointmentsSection.gamaeya)
                const Expanded(child: GamaeyaView())
              else
                // Existing Subscriptions / Reminders List or Empty State (unchanged)
                Expanded(
                  child: BaqyRefresh(
                    onRefresh: () async {
                      ref.invalidate(databaseChangesProvider);
                      ref.invalidate(remindersStreamProvider);
                    },
                    child: remindersAsync.when(
                      data: (reminders) {
                        if (reminders.isEmpty) {
                          return LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: const Center(
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      20.0,
                                      0.0,
                                      20.0,
                                      AppDimensions.tabContentBottomPadding,
                                    ),
                                    child: EmptyStateWelcomeCard(
                                      icon: Icons.event_available_rounded,
                                      title: 'نظم التزاماتك وفواتيرك',
                                      subtitle:
                                          'سجل مواعيد أقساطك وفواتيرك الدورية بالضغط على (+) والتطبيق هيفكرك بيها دايماً في ميعادها.',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(
                            left: 20.0,
                            right: 20.0,
                            top: 4.0,
                            bottom: AppDimensions.tabContentBottomPadding, // Space above FAB and bottom navigation bar
                          ),
                          itemCount: reminders.length,
                          separatorBuilder: (context, _) =>
                              const SizedBox(height: 12.0),
                          itemBuilder: (context, index) {
                            final reminder = reminders[index];
                            return ReminderCard(
                              reminder: reminder,
                              onTap: () {
                                context.push('/add-reminder', extra: reminder);
                              },
                            );
                          },
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (error, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
