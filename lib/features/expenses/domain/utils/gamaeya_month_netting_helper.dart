abstract final class GamaeyaMonthNettingHelper {
  static int computeAppliedRefundPiastres({
    required int gamaeyaInstallmentsPiastres,
    required int gamaeyaRefundsPiastres,
  }) {
    if (gamaeyaInstallmentsPiastres <= 0 || gamaeyaRefundsPiastres <= 0) {
      return 0;
    }
    return gamaeyaRefundsPiastres < gamaeyaInstallmentsPiastres
        ? gamaeyaRefundsPiastres
        : gamaeyaInstallmentsPiastres;
  }

  static ({int netSpent, int netIncome, int netGamaeyaCategory, int applied})
      applyMonthlyNetting({
    required int spentPiastres,
    required int incomePiastres,
    required int gamaeyaInstallmentsPiastres,
    required int gamaeyaRefundsPiastres,
  }) {
    final applied = computeAppliedRefundPiastres(
      gamaeyaInstallmentsPiastres: gamaeyaInstallmentsPiastres,
      gamaeyaRefundsPiastres: gamaeyaRefundsPiastres,
    );
    return (
      netSpent: spentPiastres - applied,
      netIncome: incomePiastres - applied,
      netGamaeyaCategory: gamaeyaInstallmentsPiastres - applied,
      applied: applied,
    );
  }
}
