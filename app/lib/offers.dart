/// Loan offers side by side. Offers are only comparable with the same loan, fixed period and repayment.
library;

import 'dart:math';

import 'plan.dart';

class Offer {
  Offer({required this.id, this.lender = '', this.loan = 0, this.interest = 0, this.fixedYears = 10, this.repayment = 2, this.fees = 0});

  final int id;
  String lender;

  /// Loan and fees in euros, nominal interest and first repayment in percent per year.
  double loan, interest, fixedYears, repayment, fees;

  Json toJson() => {'id': id, 'lender': lender, 'loan': loan, 'interest': interest, 'fixedYears': fixedYears, 'repayment': repayment, 'fees': fees};

  static Offer? fromJson(Object? j) {
    if (j is! Json || j['id'] is! int) return null;
    double number(String key, double high) => switch (j[key]) {
      final num v when v.isFinite => v.toDouble().clamp(0, high),
      _ => 0,
    };
    final lender = j['lender'];
    return Offer(
      id: j['id'] as int,
      lender: lender is String ? lender.substring(0, min(80, lender.length)) : '',
      loan: number('loan', 1e8),
      interest: number('interest', 20),
      fixedYears: number('fixedYears', 40),
      repayment: number('repayment', 100),
      fees: number('fees', 1e6),
    );
  }

  Offer copy() => Offer.fromJson(toJson())!;

  bool get complete => loan > 0 && interest > 0 && fixedYears > 0 && repayment > 0;

  double get monthly => loan * (interest + repayment) / 1200;

  /// Months in which something is paid during the fixed period.
  double get _months => min(fixedYears * 12, monthsToRepay(loan, interest / 100, monthly));
  double get debtAfter => remainingDebt(loan, interest / 100, monthly, fixedYears);
  double get interestPaid => monthly * _months - (loan - debtAfter);

  /// Interest and fees until the end of the fixed period.
  double get cost => interestPaid + fees;

  /// The effective yearly rate including the fees, as a fraction.
  double get effective {
    final paidOut = loan - fees, months = _months;
    if (!complete || paidOut <= 0) return 0;
    double worth(double r) => r == 0 ? monthly * months + debtAfter : monthly * (1 - pow(1 + r, -months)) / r + debtAfter * pow(1 + r, -months);
    var low = 0.0, high = 0.05; // per month
    for (var i = 0; i < 80; i++) {
      final middle = (low + high) / 2;
      worth(middle) > paidOut ? low = middle : high = middle;
    }
    return pow(1 + low, 12).toDouble() - 1;
  }

  bool comparableTo(Offer other) => (loan - other.loan).abs() < 1 && fixedYears == other.fixedYears && (repayment - other.repayment).abs() < 0.005;
}
