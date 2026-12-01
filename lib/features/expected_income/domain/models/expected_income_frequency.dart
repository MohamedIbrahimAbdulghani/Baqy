enum ExpectedIncomeFrequency {
  monthly('monthly', 1),
  quarterly('quarterly', 3),
  semiannual('semiannual', 6),
  yearly('yearly', 12),
  once('once', null);

  const ExpectedIncomeFrequency(this.value, this.stepMonths);

  final String value;
  final int? stepMonths;

  static ExpectedIncomeFrequency fromString(String raw) {
    for (final freq in values) {
      if (freq.value == raw) {
        return freq;
      }
    }
    throw ArgumentError('Unsupported expected income frequency: $raw');
  }
}
