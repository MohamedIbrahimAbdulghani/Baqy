class MonthExportCategory {
  final int categoryId;
  final String name;
  final String colorHex;
  final int totalAmount; // integer piastres
  final int transactionCount;
  final double percentage; // percentage of total month expenses

  const MonthExportCategory({
    required this.categoryId,
    required this.name,
    required this.colorHex,
    required this.totalAmount,
    required this.transactionCount,
    required this.percentage,
  });
}

class MonthExportDay {
  final DateTime date;
  final int dayNumber;
  final String dayName;
  final int totalAmount; // integer piastres

  const MonthExportDay({
    required this.date,
    required this.dayNumber,
    required this.dayName,
    required this.totalAmount,
  });
}

class MonthExportTransaction {
  final int id;
  final DateTime createdAt;
  final String dateText;
  final String dayName;
  final String timeText;
  final String categoryName;
  final String categoryColorHex;
  final String description;
  final String? note;
  final String kind; // expense / income / saving
  final String typeText; // localized string
  final int amount; // integer piastres

  const MonthExportTransaction({
    required this.id,
    required this.createdAt,
    required this.dateText,
    required this.dayName,
    required this.timeText,
    required this.categoryName,
    required this.categoryColorHex,
    required this.description,
    this.note,
    required this.kind,
    required this.typeText,
    required this.amount,
  });
}

class MonthExportDebtMovement {
  final DateTime date;
  final String dateText;
  final String kind; // 'debt_lent' | 'debt_borrowed' | 'debt_repaid' | 'debt_received'
  final String personName;
  final int signedAmount; // integer piastres (+ for borrowed/received, - for lent/repaid)

  const MonthExportDebtMovement({
    required this.date,
    required this.dateText,
    required this.kind,
    required this.personName,
    required this.signedAmount,
  });
}

class MonthExportData {
  final String yearMonth;
  final String monthTitle;
  final int budget; // integer piastres
  final int income; // integer piastres
  final int monthMoney; // integer piastres: budget + income
  final int expenses; // integer piastres
  final int remaining; // integer piastres
  final int debtLent; // integer piastres
  final int debtBorrowed; // integer piastres
  final int debtRepaidByMe; // integer piastres
  final int debtReceivedBack; // integer piastres
  final int appliedGamaeyaRefund; // integer piastres
  final int operationsCount;
  final DateTime createdAt;
  final List<MonthExportCategory> categories;
  final List<MonthExportDay> dailyExpenses;
  final List<MonthExportTransaction> transactions;
  final List<MonthExportDebtMovement> debtMovements;

  const MonthExportData({
    required this.yearMonth,
    required this.monthTitle,
    required this.budget,
    required this.income,
    this.monthMoney = 0,
    required this.expenses,
    required this.remaining,
    this.debtLent = 0,
    this.debtBorrowed = 0,
    this.debtRepaidByMe = 0,
    this.debtReceivedBack = 0,
    this.appliedGamaeyaRefund = 0,
    required this.operationsCount,
    required this.createdAt,
    required this.categories,
    required this.dailyExpenses,
    required this.transactions,
    this.debtMovements = const [],
  });

  int get debtNet =>
      debtBorrowed - debtRepaidByMe - debtLent + debtReceivedBack;

  bool get hasDebtMovement =>
      debtLent > 0 ||
      debtBorrowed > 0 ||
      debtRepaidByMe > 0 ||
      debtReceivedBack > 0;
}
