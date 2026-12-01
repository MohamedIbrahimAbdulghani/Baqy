import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/notification_service.dart';

/// Controller responsible for monitoring monthly budget thresholds,
/// determining dynamic UI indicator colors, and managing anti-spam notification triggers.
abstract final class BudgetMonitorController {
  /// Harmonious red shade for budget warnings
  static const Color warningRed = Color(0xFFE53935);

  /// Default calm green shade
  static const Color defaultGreen = AppColors.mainGreen;

  static const double warningThreshold80 = 0.80;
  static const double warningThreshold100 = 1.00;

  /// Evaluates whether the 80% budget warning threshold is reached.
  /// When [spentAmount] is provided, checks spent >= 80% of [totalBudget] (unaffected by debts).
  /// Falls back to legacy remaining <= 25% when [spentAmount] is null.
  static bool isThresholdReached({
    required double? totalBudget,
    double? remainingAmount,
    double? spentAmount,
  }) {
    if (totalBudget == null || totalBudget <= 0) return false;
    if (spentAmount != null) {
      return spentAmount >= (totalBudget * warningThreshold80);
    }
    if (remainingAmount == null) return false;

    // Legacy fallback: remaining budget <= 25% of total budget
    return remainingAmount <= (totalBudget * 0.25);
  }

  /// Evaluates whether 100% of [totalBudget] has been spent.
  static bool isFullBudgetReached({
    required double? totalBudget,
    required double? spentAmount,
  }) {
    if (totalBudget == null || totalBudget <= 0 || spentAmount == null) {
      return false;
    }
    return spentAmount >= (totalBudget * warningThreshold100);
  }

  /// Returns the reactive indicator color: Red if warning threshold reached, else default Green.
  static Color getIndicatorColor({
    required double? totalBudget,
    double? remainingAmount,
    double? spentAmount,
  }) {
    if (isThresholdReached(
      totalBudget: totalBudget,
      remainingAmount: remainingAmount,
      spentAmount: spentAmount,
    )) {
      return warningRed;
    }
    return defaultGreen;
  }

  /// Evaluates the budget status and dispatches local push notifications (80% and 100%)
  /// once per threshold crossing per month.
  static Future<void> evaluateAndNotify({
    required double totalBudget,
    double? remainingAmount,
    double? spentAmount,
    required String currentMonthKey,
    String? userId,
  }) async {
    if (totalBudget <= 0) return;

    final now = DateTime.now();
    final actualCurrentMonthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    // Only alert for the active current month, never past historical months
    if (currentMonthKey != actualCurrentMonthKey) return;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String userPrefix = (userId != null && userId.isNotEmpty) ? '${userId}_' : '';
    final String prefKey80 = 'budget_alert_sent_$userPrefix$currentMonthKey';
    final String prefKey100 = 'budget_alert_100_sent_$userPrefix$currentMonthKey';

    if (spentAmount != null) {
      final bool hasAlerted80 = prefs.getBool(prefKey80) ?? false;
      final bool hasAlerted100 = prefs.getBool(prefKey100) ?? false;
      final bool reached100 = isFullBudgetReached(
        totalBudget: totalBudget,
        spentAmount: spentAmount,
      );
      final bool reached80 = isThresholdReached(
        totalBudget: totalBudget,
        spentAmount: spentAmount,
      );

      if (reached100) {
        if (!hasAlerted100) {
          if (kDebugMode) {
            debugPrint(
              '[BUDGET_ALERT] 100% threshold reached: spent $spentAmount >= $totalBudget. Sending alert!',
            );
          }
          await prefs.setBool(prefKey100, true);
          await prefs.setBool(prefKey80, true);
          await NotificationService.instance.showBudgetWarningNotification(
            totalBudget: totalBudget,
            remainingAmount: 0,
          );
        }
      } else if (reached80) {
        if (hasAlerted100) {
          await prefs.setBool(prefKey100, false);
        }
        if (!hasAlerted80) {
          if (kDebugMode) {
            debugPrint(
              '[BUDGET_ALERT] 80% threshold reached: spent $spentAmount >= 80% of $totalBudget. Sending alert!',
            );
          }
          await prefs.setBool(prefKey80, true);
          await NotificationService.instance.showBudgetWarningNotification(
            totalBudget: totalBudget,
            remainingAmount: (totalBudget - spentAmount).clamp(0.0, totalBudget),
          );
        }
      } else {
        if (hasAlerted80) {
          await prefs.setBool(prefKey80, false);
        }
        if (hasAlerted100) {
          await prefs.setBool(prefKey100, false);
        }
      }
      return;
    }

    final bool hasAlerted = prefs.getBool(prefKey80) ?? false;
    final bool reached = isThresholdReached(
      totalBudget: totalBudget,
      remainingAmount: remainingAmount,
    );

    if (reached) {
      if (!hasAlerted) {
        if (kDebugMode) {
          debugPrint(
            '[BUDGET_ALERT] Threshold reached: remaining $remainingAmount <= 25% of total $totalBudget. Sending alert!',
          );
        }
        await prefs.setBool(prefKey80, true);
        await NotificationService.instance.showBudgetWarningNotification(
          totalBudget: totalBudget,
          remainingAmount: remainingAmount,
        );
      }
    } else {
      if (hasAlerted) {
        if (kDebugMode) {
          debugPrint(
            '[BUDGET_ALERT] Balance rose above 25%: remaining $remainingAmount > 25% of total $totalBudget. Re-arming alert!',
          );
        }
        await prefs.setBool(prefKey80, false);
      }
    }
  }

  /// Resets the alert flags for a given month key only when the user explicitly modifies the budget
  static Future<void> resetAlertFlag(String currentMonthKey, {String? userId}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String userPrefix = (userId != null && userId.isNotEmpty) ? '${userId}_' : '';
    await prefs.setBool('budget_alert_sent_$userPrefix$currentMonthKey', false);
    await prefs.setBool('budget_alert_100_sent_$userPrefix$currentMonthKey', false);
  }
}
