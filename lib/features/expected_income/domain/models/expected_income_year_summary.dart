/// Aggregated expected income summary for a given calendar year (Cairo time).
class ExpectedIncomeYearSummary {
  const ExpectedIncomeYearSummary({
    required this.year,
    required this.totalExpectedPiastres,
    required this.monthlyTotalsPiastres,
    required this.sourcesCount,
  });

  final int year;
  final int totalExpectedPiastres;
  final List<int> monthlyTotalsPiastres; // 12 entries: index 0 = Jan .. 11 = Dec
  final int sourcesCount;
}
