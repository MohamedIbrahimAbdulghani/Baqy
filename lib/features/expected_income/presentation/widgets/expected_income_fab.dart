import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../providers/expected_income_providers.dart';

/// Circular "+" Floating Action Button for the "دخل متوقع" tab inside المواعيد,
/// matching the circular "+" FAB across the rest of the app.
/// Hidden on read-only past archive years.
class ExpectedIncomeFab extends ConsumerWidget {
  const ExpectedIncomeFab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(expectedIncomeClockProvider)();
    final currentCairoYear = ExpectedIncomeCalculator.nowInCairo(now).year;
    final selectedYear = ref.watch(expectedIncomeSelectedYearProvider);
    if (selectedYear < currentCairoYear) {
      return const SizedBox.shrink();
    }

    return Container(
      width: 58.0,
      height: 58.0,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.mainGreen,
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10.0,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: () {
            context.push('/add-expected-income');
          },
          customBorder: const CircleBorder(),
          child: const Center(
            child: Icon(
              Icons.add,
              color: Colors.white,
              size: 30.0,
            ),
          ),
        ),
      ),
    );
  }
}
