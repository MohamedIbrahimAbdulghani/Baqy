import 'package:flutter/material.dart';
import '../../../../core/utils/reminder_icon_helper.dart';

/// Resolves a suitable Material icon for an expected income plan name.
abstract final class ExpectedIncomeIconHelper {
  static const IconData defaultIcon = Icons.account_balance_wallet_outlined;

  static const List<({IconData icon, List<String> keywords})> _incomeMappings = [
    (
      icon: Icons.eco_outlined,
      keywords: ['أرض', 'ارض', 'زراعة', 'مزرعة', 'فدان', 'محصول'],
    ),
    (
      icon: Icons.apartment_outlined,
      keywords: ['شقة', 'عمارة', 'محل', 'مكتب', 'عقار'],
    ),
    (
      icon: Icons.directions_car_outlined,
      keywords: ['عربية', 'سيارة', 'أوبر', 'اوبر', 'كريم'],
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      keywords: ['مرتب', 'راتب', 'معاش', 'مكافأة', 'حافز'],
    ),
    (
      icon: Icons.trending_up_rounded,
      keywords: ['أرباح', 'ارباح', 'استثمار', 'أسهم', 'اسهم', 'عائد', 'وديعة', 'شهادة'],
    ),
  ];

  static IconData resolveIcon(String name) {
    final normalized = name.toLowerCase().trim();
    if (normalized.isEmpty) return defaultIcon;

    for (final mapping in _incomeMappings) {
      for (final kw in mapping.keywords) {
        if (normalized.contains(kw.toLowerCase())) {
          return mapping.icon;
        }
      }
    }

    final fallback = ReminderIconHelper.resolveIcon(name);
    return fallback == ReminderIconHelper.defaultIcon ? defaultIcon : fallback;
  }
}
