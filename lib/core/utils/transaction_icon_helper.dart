import 'package:flutter/material.dart';
import '../../features/expected_income/presentation/utils/expected_income_icon_helper.dart';
import '../../features/expenses/domain/models/category_item.dart';
import '../../features/expenses/domain/models/transaction_item.dart';
import '../constants/app_colors.dart';
import 'category_icon_helper.dart';

/// Unified icon and accent color resolution for transactions and categories
/// across Home ("آخر المصاريف"), Month Details ("تفاصيل الشهر"), and sheets.
abstract final class TransactionIconHelper {
  static const Color gamaeyaColor = Color(0xFF2A9D8F);
  static const String _gamaeyaName = 'جمعيات';
  static const String _subscriptionsName = 'اشتراكات';

  /// Resolves the canonical icon for a [CategoryItem], ensuring system
  /// categories like "جمعيات" and "اشتراكات" always render consistently.
  static IconData resolveCategoryIcon(CategoryItem? category) {
    final trimmedName = category?.name.trim() ?? '';
    if (trimmedName == _gamaeyaName) {
      return Icons.groups_rounded;
    }
    if (trimmedName == _subscriptionsName) {
      return Icons.subscriptions_outlined;
    }
    return CategoryIconHelper.getIcon(category?.icon);
  }

  /// Resolves the canonical icon and color for a [TransactionItem] so that
  /// Expected Income, Gamaeya, Subscriptions, and Debts match their dedicated screens.
  static ({IconData icon, Color color}) resolveTransactionVisual(
    TransactionItem transaction,
  ) {
    if (transaction.isDebtMovement) {
      return (
        icon: Icons.handshake_outlined,
        color: AppColors.secondaryText,
      );
    }
    if (transaction.isExpectedIncome) {
      return (
        icon: ExpectedIncomeIconHelper.resolveIcon(transaction.description),
        color: AppColors.mainGreen,
      );
    }
    if (transaction.isGamaeyaMovement) {
      return (
        icon: Icons.groups_rounded,
        color: transaction.category?.name.trim() == _gamaeyaName
            ? CategoryIconHelper.parseColor(transaction.category?.color)
            : gamaeyaColor,
      );
    }
    if (transaction.category?.name.trim() == _subscriptionsName) {
      return (
        icon: Icons.subscriptions_outlined,
        color: CategoryIconHelper.parseColor(
          transaction.category?.color ?? '#8B7DB8',
        ),
      );
    }
    return (
      icon: resolveCategoryIcon(transaction.category),
      color: CategoryIconHelper.parseColor(transaction.category?.color),
    );
  }
}
