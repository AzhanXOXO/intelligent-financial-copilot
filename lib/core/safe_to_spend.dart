/// "Safe to spend today": how much a user can spend per remaining day of the
/// current month without exceeding their plan, and whether their current
/// spending pace will make the money last.
///
/// The plan is the monthly budget when one is set, otherwise the month's
/// income. All amounts are integer cents.
enum SafeToSpendBasis { budget, income, none }

class SafeToSpend {
  const SafeToSpend({
    required this.basis,
    required this.dailyCents,
    required this.remainingCents,
    required this.daysLeft,
    required this.runOutDay,
  });

  final SafeToSpendBasis basis;

  /// Amount that can be spent each remaining day (0 when overspent).
  final int dailyCents;

  /// Plan minus spending so far; negative when overspent.
  final int remainingCents;

  /// Days left in the month, including today.
  final int daysLeft;

  /// Day of the month the plan runs out at the current daily pace, or null
  /// when the money lasts the whole month (or nothing has been spent yet).
  final int? runOutDay;

  bool get hasPlan => basis != SafeToSpendBasis.none;
  bool get overspent => hasPlan && remainingCents <= 0;
  bool get runsOutEarly => !overspent && runOutDay != null;

  /// Returns null when [period] is not the month containing [today]: a daily
  /// allowance only makes sense for the month in progress.
  static SafeToSpend? forMonth({
    required DateTime today,
    required DateTime period,
    required int incomeCents,
    required int expenseCents,
    required int budgetCents,
  }) {
    if (period.year != today.year || period.month != today.month) return null;
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final daysLeft = daysInMonth - today.day + 1;
    final basis = budgetCents > 0
        ? SafeToSpendBasis.budget
        : incomeCents > 0
        ? SafeToSpendBasis.income
        : SafeToSpendBasis.none;
    final plan = switch (basis) {
      SafeToSpendBasis.budget => budgetCents,
      SafeToSpendBasis.income => incomeCents,
      SafeToSpendBasis.none => 0,
    };
    final remaining = plan - expenseCents;
    int? runOutDay;
    if (basis != SafeToSpendBasis.none && expenseCents > 0 && remaining > 0) {
      // Spending per elapsed day so far, projected forward.
      final day = (plan * today.day / expenseCents).ceil();
      if (day < daysInMonth) runOutDay = day;
    }
    return SafeToSpend(
      basis: basis,
      dailyCents: remaining > 0 ? remaining ~/ daysLeft : 0,
      remainingCents: remaining,
      daysLeft: daysLeft,
      runOutDay: runOutDay,
    );
  }
}
