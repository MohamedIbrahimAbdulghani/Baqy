import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/expected_income_providers.dart';

/// Three-option segmented switch at the top of "المواعيد": "اشتراكات | دخل متوقع | جمعيات".
class AppointmentsSectionSwitch extends StatelessWidget {
  const AppointmentsSectionSwitch({
    super.key,
    required this.selected,
    required this.subscriptionsLabel,
    required this.expectedIncomeLabel,
    this.gamaeyaLabel = 'جمعيات',
    required this.onChanged,
  });

  final AppointmentsSection selected;
  final String subscriptionsLabel;
  final String expectedIncomeLabel;
  final String gamaeyaLabel;
  final ValueChanged<AppointmentsSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: AppColors.subtleButton,
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              label: subscriptionsLabel,
              isSelected: selected == AppointmentsSection.subscriptions,
              onTap: () => onChanged(AppointmentsSection.subscriptions),
            ),
          ),
          const SizedBox(width: 4.0),
          Expanded(
            child: _SegmentItem(
              label: expectedIncomeLabel,
              isSelected: selected == AppointmentsSection.expectedIncome,
              onTap: () => onChanged(AppointmentsSection.expectedIncome),
            ),
          ),
          const SizedBox(width: 4.0),
          Expanded(
            child: _SegmentItem(
              label: gamaeyaLabel,
              isSelected: selected == AppointmentsSection.gamaeya,
              onTap: () => onChanged(AppointmentsSection.gamaeya),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.card : Colors.transparent,
      borderRadius: BorderRadius.circular(11.0),
      elevation: isSelected ? 0.5 : 0.0,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11.0),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44.0),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15.0,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppColors.darkGreen : AppColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}
