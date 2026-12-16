import '../models/budget_models.dart';

/// Dynamic 7–14 Day Cash-Flow Forecasting Engine (§3.1.4).
///
/// Computes per-envelope and portfolio-wide daily burn rates from actual
/// recorded expense transactions and projects forward balances over 7 or 14
/// days, flagging envelopes at risk of shortfall.
class CashFlowForecastEngine {
  CashFlowForecastEngine._();

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// Calculates daily average burn rate (PKR/day) for a single envelope based
  /// on recorded expense transactions in the last [lookbackDays] days.
  static double estimateDailyBurnRate({
    required BudgetEnvelope envelope,
    required List<BudgetTransaction> transactions,
    int lookbackDays = 14,
  }) {
    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: lookbackDays));

    final recentExpenses = transactions.where(
      (tx) =>
          !tx.isIncome &&
          tx.envelopeId == envelope.id &&
          tx.timestamp.isAfter(cutoff),
    );

    final totalSpent = recentExpenses.fold<double>(
      0.0,
      (sum, tx) => sum + tx.amount,
    );

    if (totalSpent <= 0) {
      // Protected reserves (Savings / Emergency) default to zero burn unless used
      if (envelope.id == 'env_savings' || envelope.id == 'env_emergency') {
        return 0.0;
      }
      // Subtle baseline burn estimate (1.5% of monthly target / day) if no logs yet
      return (envelope.targetAllocation * 0.015).roundToDouble();
    }

    // Determine effective span (at least 7 days to avoid single-day spike distortion)
    DateTime earliest = now;
    for (final tx in recentExpenses) {
      if (tx.timestamp.isBefore(earliest)) earliest = tx.timestamp;
    }
    final activeDays = now.difference(earliest).inDays.clamp(7, lookbackDays);
    return totalSpent / activeDays;
  }

  /// Generates a complete [horizonDays] (7 or 14) forecast across all envelopes.
  static CashFlowForecastSummary generate({
    required List<BudgetEnvelope> envelopes,
    required List<BudgetTransaction> transactions,
    int horizonDays = 7,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final envelopeForecasts = <EnvelopeForecast>[];
    final totalByDay = List<double>.filled(horizonDays + 1, 0.0);
    double totalBurnRate = 0.0;

    for (final env in envelopes) {
      final burnRate = estimateDailyBurnRate(
        envelope: env,
        transactions: transactions,
      );
      totalBurnRate += burnRate;

      final points = <ForecastDayPoint>[];
      int? shortfallDay;

      for (int d = 0; d <= horizonDays; d++) {
        final date = today.add(Duration(days: d));
        final projected = env.currentBalance - (burnRate * d);
        totalByDay[d] += projected;

        if (d > 0 && shortfallDay == null && projected < 0) {
          shortfallDay = d;
        }

        points.add(
          ForecastDayPoint(
            dayIndex: d,
            date: date,
            shortLabel: d == 0
                ? 'Today'
                : horizonDays <= 7
                ? _weekdays[date.weekday - 1]
                : 'D$d',
            projectedBalance: projected,
          ),
        );
      }

      final endBalance = points.last.projectedBalance;
      final isTight =
          shortfallDay == null &&
          env.targetAllocation > 0 &&
          burnRate > 0 &&
          endBalance < (env.targetAllocation * 0.15);

      envelopeForecasts.add(
        EnvelopeForecast(
          envelope: env,
          dailyBurnRate: burnRate,
          projectedEndBalance: endBalance,
          shortfallDay: shortfallDay,
          isTight: isTight,
          points: points,
        ),
      );
    }

    final totalPoints = <ForecastDayPoint>[
      for (int d = 0; d <= horizonDays; d++)
        ForecastDayPoint(
          dayIndex: d,
          date: today.add(Duration(days: d)),
          shortLabel: d == 0
              ? 'Today'
              : horizonDays <= 7
              ? _weekdays[today.add(Duration(days: d)).weekday - 1]
              : 'D$d',
          projectedBalance: totalByDay[d],
        ),
    ];

    return CashFlowForecastSummary(
      horizonDays: horizonDays,
      currentTotalBalance: totalByDay.first,
      projectedEndTotalBalance: totalByDay.last,
      totalDailyBurnRate: totalBurnRate,
      totalPoints: totalPoints,
      envelopeForecasts: envelopeForecasts,
    );
  }
}
