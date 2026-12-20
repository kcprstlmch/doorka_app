import 'dart:math' as math;

class EnergyCostProjection {
  const EnergyCostProjection({
    required this.monthlyBillAfterPeriod,
    required this.totalWithIncreases,
    required this.totalWithoutIncreases,
  });

  final double monthlyBillAfterPeriod;
  final double totalWithIncreases;
  final double totalWithoutIncreases;
}

EnergyCostProjection projectEnergyCosts({
  required double monthlyBill,
  required double annualIncreasePercent,
  required int years,
}) {
  final annualRate = annualIncreasePercent / 100;
  final growth = _pow(1 + annualRate, years);
  final totalWithIncreases = annualRate == 0
      ? monthlyBill * years * 12
      : monthlyBill * 12 * (growth - 1) / annualRate;
  return EnergyCostProjection(
    monthlyBillAfterPeriod: monthlyBill * growth,
    totalWithIncreases: totalWithIncreases,
    totalWithoutIncreases: monthlyBill * years * 12,
  );
}

class LoanEstimate {
  const LoanEstimate({
    required this.financedAmount,
    required this.commissionAmount,
    required this.monthlyInstallment,
    required this.averageCapital,
    required this.averageInterest,
  });

  final double financedAmount;
  final double commissionAmount;
  final double monthlyInstallment;
  final double averageCapital;
  final double averageInterest;
}

LoanEstimate estimateLoan({
  required double investmentAmount,
  required double downPayment,
  required double rrsoPercent,
  required int months,
  required double commissionPercent,
}) {
  final financedAmount = investmentAmount - downPayment;
  final commissionAmount = financedAmount * commissionPercent / 100;
  final principal = financedAmount + commissionAmount;
  final monthlyRate = _pow(1 + rrsoPercent / 100, 1 / 12) - 1;
  final installment = monthlyRate == 0
      ? principal / months
      : principal * monthlyRate / (1 - _pow(1 + monthlyRate, -months));
  final averageCapital = principal / months;
  return LoanEstimate(
    financedAmount: financedAmount,
    commissionAmount: commissionAmount,
    monthlyInstallment: installment,
    averageCapital: averageCapital,
    averageInterest: (installment - averageCapital)
        .clamp(0, double.infinity)
        .toDouble(),
  );
}

double _pow(num value, num exponent) => math.pow(value, exponent).toDouble();
