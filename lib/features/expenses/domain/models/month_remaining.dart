class MonthRemaining {
  const MonthRemaining({
    required this.yearMonth,
    required this.budget, // integer piastres
    required this.income, // integer piastres
    required this.monthMoney, // integer piastres: budget + income
    required this.expenses, // integer piastres
    required this.remaining, // integer piastres: monthMoney - expenses - goalSavings + borrowed - repaidByMe - lent + receivedBack
    this.goalSavings = 0, // integer piastres
    this.debtLent = 0, // integer piastres
    this.debtBorrowed = 0, // integer piastres
    this.debtRepaidByMe = 0, // integer piastres
    this.debtReceivedBack = 0, // integer piastres
  });

  final String yearMonth;
  final int budget;
  final int income;
  final int monthMoney;
  final int expenses;
  final int remaining;
  final int goalSavings;
  final int debtLent;
  final int debtBorrowed;
  final int debtRepaidByMe;
  final int debtReceivedBack;

  int get debtNet =>
      debtBorrowed - debtRepaidByMe - debtLent + debtReceivedBack;

  bool get hasDebtMovement =>
      debtLent > 0 ||
      debtBorrowed > 0 ||
      debtRepaidByMe > 0 ||
      debtReceivedBack > 0;
}

