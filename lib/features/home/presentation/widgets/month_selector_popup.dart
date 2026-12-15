import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';

class MonthSelectorPopup extends ConsumerStatefulWidget {
  const MonthSelectorPopup({
    super.key,
    required this.selectedYear,
    required this.selectedMonth,
    required this.availableYears,
    required this.monthsWithData,
    required this.onSelectMonth,
    required this.onClose,
    this.clock,
  });

  final int selectedYear;
  final int selectedMonth;
  final List<int> availableYears;
  final Set<int> monthsWithData;
  final void Function(int year, int month) onSelectMonth;
  final VoidCallback onClose;
  final DateTime Function()? clock;

  @override
  ConsumerState<MonthSelectorPopup> createState() => _MonthSelectorPopupState();
}

class _MonthSelectorPopupState extends ConsumerState<MonthSelectorPopup> {
  late int _activeYear;
  bool _showingMonths = false;

  @override
  void initState() {
    super.initState();
    _activeYear = widget.selectedYear;
  }

  @override
  void didUpdateWidget(covariant MonthSelectorPopup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedYear != widget.selectedYear && !_showingMonths) {
      _activeYear = widget.selectedYear;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250.0,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 18.0,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
      child: _showingMonths ? _buildMonthsView() : _buildYearsView(),
    );
  }

  /// View 1: Years Popup (never shows years after current local year)
  Widget _buildYearsView() {
    final nowYear = (widget.clock ?? DateTime.now)().year;
    final visibleYears =
        widget.availableYears.where((y) => y <= nowYear).toList();
    final yearsToShow =
        visibleYears.isEmpty ? <int>[nowYear] : visibleYears;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: yearsToShow.map((year) {
        final bool isSelected = year == widget.selectedYear;

        return InkWell(
          onTap: () {
            setState(() {
              _activeYear = year;
              _showingMonths = true;
            });
          },
          borderRadius: BorderRadius.circular(10.0),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44.0),
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            margin: const EdgeInsets.symmetric(vertical: 2.0),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.lightGreen : Colors.transparent,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isSelected)
                  Icon(
                    Icons.check,
                    color: AppColors.darkGreen,
                    size: 20.0,
                  )
                else
                  const SizedBox(width: 20.0),
                Text(
                  NumberFormatter.formatDigits(year),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.0,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.darkGreen : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// View 2: Months Popup (reads data for [_activeYear], not stale [selectedYear])
  Widget _buildMonthsView() {
    final now = (widget.clock ?? DateTime.now)();
    final activeMonthsAsync = ref.watch(monthsWithDataProvider(_activeYear));
    final Set<int> monthsForActiveYear = activeMonthsAsync.value ??
        (_activeYear == widget.selectedYear
            ? widget.monthsWithData
            : const <int>{});

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Year header row (tapping switches back to years list)
        InkWell(
          onTap: () {
            setState(() {
              _showingMonths = false;
            });
          },
          borderRadius: BorderRadius.circular(8.0),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44.0),
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.text,
                  size: 22.0,
                ),
                Text(
                  NumberFormatter.formatDigits(_activeYear),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6.0),
        Divider(
          color: AppColors.dividers,
          height: 1.0,
          thickness: 1.0,
        ),
        const SizedBox(height: 8.0),

        // 4 rows x 3 months (single layout pass, no shrinkWrap GridView overhead)
        for (var row = 0; row < 4; row++) ...[
          if (row > 0) const SizedBox(height: 6.0),
          Row(
            children: [
              for (var col = 0; col < 3; col++) ...[
                if (col > 0) const SizedBox(width: 6.0),
                Expanded(
                  child: _buildMonthCell(
                    monthNumber: row * 3 + col + 1,
                    now: now,
                    monthsForActiveYear: monthsForActiveYear,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildMonthCell({
    required int monthNumber,
    required DateTime now,
    required Set<int> monthsForActiveYear,
  }) {
    final String monthName = ArabicDateHelper.getMonthName(monthNumber);

    final bool isSelected =
        _activeYear == widget.selectedYear && monthNumber == widget.selectedMonth;
    final bool isCurrentCalendarMonth =
        _activeYear == now.year && monthNumber == now.month;
    final bool isFuture = _activeYear > now.year ||
        (_activeYear == now.year && monthNumber > now.month);
    final bool hasData = monthsForActiveYear.contains(monthNumber);

    // Future months are never tappable; current month, selected month, or past month with data is tappable.
    final bool isTappable =
        !isFuture && (hasData || isCurrentCalendarMonth || isSelected);

    if (isSelected) {
      return InkWell(
        onTap: () => widget.onSelectMonth(_activeYear, monthNumber),
        borderRadius: BorderRadius.circular(8.0),
        child: Container(
          height: 44.0,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(8.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check,
                  color: AppColors.darkGreen,
                  size: 14.0,
                ),
                const SizedBox(width: 3.0),
                Text(
                  monthName,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isTappable) {
      return InkWell(
        onTap: () => widget.onSelectMonth(_activeYear, monthNumber),
        borderRadius: BorderRadius.circular(8.0),
        child: Container(
          height: 44.0,
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              monthName,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ),
      );
    }

    // Faded and not tappable (no data or future)
    return Container(
      height: 44.0,
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          monthName,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13.0,
            fontWeight: FontWeight.w400,
            color: AppColors.secondaryText.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
