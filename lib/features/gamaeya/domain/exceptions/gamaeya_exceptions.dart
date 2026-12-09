class DuplicateGamaeyaPaymentException implements Exception {
  const DuplicateGamaeyaPaymentException([
    this.message = 'تم دفع قسط هذا الشهر بالفعل',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaPayoutAlreadyReceivedException implements Exception {
  const GamaeyaPayoutAlreadyReceivedException([
    this.message = 'تم تسجيل قبض هذه الجمعية بالفعل',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaCannotDeleteWithPaymentsException implements Exception {
  const GamaeyaCannotDeleteWithPaymentsException([
    this.message = 'لا يمكن حذف الجمعية بعد دفع قسط واحد على الأقل',
  ]);

  final String message;

  @override
  String toString() => message;
}

class NoAvailableGamaeyaException implements Exception {
  const NoAvailableGamaeyaException([
    this.message = 'مفيش جمعيات متاحة',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaSelectionRequiredException implements Exception {
  const GamaeyaSelectionRequiredException([
    this.message = 'من فضلك اختر الجمعية',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaAmountMismatchException implements Exception {
  GamaeyaAmountMismatchException({
    required this.expectedAmount,
    required this.enteredAmount,
    String? message,
  }) : message = message ??
            'قسط الجمعية ${_formatEgp(expectedAmount)} جنيه، ومينفعش تسجّل ${_formatEgp(enteredAmount)}';

  final double expectedAmount;
  final double enteredAmount;
  final String message;

  static String _formatEgp(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.001) {
      return rounded.toInt().toString();
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  String toString() => message;
}

class GamaeyaLockedExpenseException extends UnsupportedError {
  GamaeyaLockedExpenseException([
    super.message = 'قسط الجمعية مقفول ومينفعش يتعدّل أو يتمسح',
  ]);
}

class GamaeyaAlreadyPaidThisMonthException implements Exception {
  const GamaeyaAlreadyPaidThisMonthException([
    this.message = 'لا يمكنك دفع قسطين في نفس الشهر',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaInstallmentNotDueYetException implements Exception {
  GamaeyaInstallmentNotDueYetException({
    required this.year,
    required this.month,
    String? message,
  }) : message = message ?? 'لا يمكنك دفع القسط قبل ما يبدأ شهره';

  final int year;
  final int month;
  final String message;

  @override
  String toString() => message;
}

class GamaeyaPayoutNotDueYetException implements Exception {
  GamaeyaPayoutNotDueYetException({
    required this.year,
    required this.month,
    String? message,
  }) : message = message ?? 'ميعاد قبض الجمعية لسه مجاش';

  final int year;
  final int month;
  final String message;

  @override
  String toString() => message;
}

class GamaeyaCancelledException implements Exception {
  const GamaeyaCancelledException([
    this.message = 'الجمعية دي ملغية',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaCannotCancelAfterPayoutException implements Exception {
  const GamaeyaCannotCancelAfterPayoutException([
    this.message = 'مينفعش تلغي الجمعية بعد ما قبضتها ولسه عليك أقساط',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaUnpaidInstallmentsBeforePayoutException implements Exception {
  GamaeyaUnpaidInstallmentsBeforePayoutException({
    required this.unpaidCount,
    String? message,
  }) : message = message ??
            (unpaidCount == 1
                ? 'لازم تدفع القسط الشهري الأول'
                : 'لسه عليك $unpaidCount قسط، ادفعهم الأول');

  final int unpaidCount;
  final String message;

  @override
  String toString() => message;
}

class GamaeyaRefundExceedsPaidException implements Exception {
  const GamaeyaRefundExceedsPaidException([
    this.message = 'مبلغ الاسترجاع أكبر من المتبقي المستحق من الأقساط المدفوعة',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaRefundNotAllowedException implements Exception {
  const GamaeyaRefundNotAllowedException([
    this.message = 'لا يمكن تسجيل استرجاع لهذه الجمعية',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GamaeyaEditLockedException implements Exception {
  const GamaeyaEditLockedException([
    this.message = 'لا يمكن تعديل هذه البيانات في حالة الجمعية الحالية',
  ]);

  final String message;

  @override
  String toString() => message;
}
