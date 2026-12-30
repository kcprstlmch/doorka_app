import 'package:doorka/features/settings/calculator_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('energy projection applies annual compound increases', () {
    final result = projectEnergyCosts(
      monthlyBill: 300,
      annualIncreasePercent: 10,
      years: 10,
    );

    expect(result.monthlyBillAfterPeriod, closeTo(778.122, 0.01));
    expect(result.totalWithoutIncreases, 36000);
    expect(result.totalWithIncreases, closeTo(57374.7, 0.1));
  });

  test('loan estimate keeps commission separate and averages components', () {
    final result = estimateLoan(
      investmentAmount: 30000,
      downPayment: 5000,
      rrsoPercent: 10,
      months: 120,
      commissionPercent: 5,
    );

    expect(result.financedAmount, 25000);
    expect(result.commissionAmount, 1250);
    expect(result.averageCapital, closeTo(218.75, 0.001));
    expect(
      result.averageCapital + result.averageInterest,
      closeTo(result.monthlyInstallment, 0.001),
    );
  });

  test('zero-rate loan divides financed amount evenly', () {
    final result = estimateLoan(
      investmentAmount: 12000,
      downPayment: 2000,
      rrsoPercent: 0,
      months: 100,
      commissionPercent: 0,
    );

    expect(result.monthlyInstallment, 100);
    expect(result.averageCapital, 100);
    expect(result.averageInterest, 0);
  });
}
