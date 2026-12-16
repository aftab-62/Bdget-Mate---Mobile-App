import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/budget_models.dart';
import '../../services/budget_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/budget_action_sheets.dart';
import '../../widgets/slate_logo.dart';

/// Ledger Review & Cash-Flow Forecast tab combining:
/// 1. Monthly Review (`11/Monthly review.png` — Cash flow this month: Earned income,
///    Recorded expenses, Net change, Income/Expenses horizontal bars, Origami Bird banner).
/// 2. Dynamic 7 & 14-Day Cash-Flow Forecast & Shortfall Risk Engine (§3.1.4).
class ForecastsTab extends StatefulWidget {
  final VoidCallback? onCheckBalances;

  const ForecastsTab({super.key, this.onCheckBalances});

  @override
  State<ForecastsTab> createState() => _ForecastsTabState();
}

class _ForecastsTabState extends State<ForecastsTab> {
  int _horizonDays = 7;

  @override
  Widget build(BuildContext context) {
    final controller = BudgetController.instance;
    final forecast = controller.computeForecast(horizonDays: _horizonDays);
    final hidden = controller.hideBalances;
    final currency = controller.currency;
    final atRisk = forecast.atRiskEnvelopes;

    final earnedIncome = controller.earnedIncomeThisMonth;
    final recordedExpenses = controller.recordedExpensesThisMonth;
    final netChange = controller.netChangeThisMonth;
    final maxBarVal = math.max(math.max(earnedIncome, recordedExpenses), 1.0);
    final incomeCovered = netChange >= 0;

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: [
        Text(
          formatLedgerPeriod(currency),
          style: LedgerTypography.periodMeta(),
        ),
        const SizedBox(height: 8),
        Text(
          'Review',
          style: LedgerTypography.serif(fontSize: 32, height: 1.1),
        ),
        const SizedBox(height: 18),

        // 1. MONTHLY REVIEW — Cash flow this month card (`Web/Monthly review.png`)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: LedgerColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cash flow this month',
                style: LedgerTypography.serif(fontSize: 20),
              ),
              const SizedBox(height: 10),
              const Divider(color: LedgerColors.divider),
              _CashFlowLedgerRow(
                label: 'Earned income',
                value: formatCurrency(
                  earnedIncome,
                  currency: currency,
                  hidden: hidden,
                  includeCurrency: false,
                  includeDecimals: true,
                ),
                valueColor: LedgerColors.text,
              ),
              const Divider(color: LedgerColors.divider),
              _CashFlowLedgerRow(
                label: 'Recorded expenses',
                value: formatCurrency(
                  recordedExpenses,
                  currency: currency,
                  hidden: hidden,
                  includeCurrency: false,
                  includeDecimals: true,
                ),
                valueColor: LedgerColors.text,
              ),
              const Divider(color: LedgerColors.divider),
              _CashFlowLedgerRow(
                label: 'Net change',
                value: formatCurrency(
                  netChange,
                  currency: currency,
                  hidden: hidden,
                  includeCurrency: false,
                  includeDecimals: true,
                ),
                valueColor: incomeCovered
                    ? LedgerColors.incomeGreen
                    : LedgerColors.shortfall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Excludes opening balances, account transfers and envelope moves.',
                style: TextStyle(
                  fontSize: 12,
                  color: LedgerColors.secondaryText,
                ),
              ),
              const SizedBox(height: 16),

              // Horizontal Income vs Expenses Bars (`Web/Monthly review.png`)
              _CashFlowBarRow(
                label: 'Income',
                fraction: (earnedIncome / maxBarVal).clamp(0.0, 1.0),
                color: LedgerColors.primaryAction,
              ),
              const SizedBox(height: 12),
              _CashFlowBarRow(
                label: 'Expenses',
                fraction: (recordedExpenses / maxBarVal).clamp(0.0, 1.0),
                color: LedgerColors.shortfall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Companion Monthly Guidance Banner (`Web/Monthly review.png`)
        LedgerGuidanceBanner(
          title: incomeCovered
              ? 'Income covered your recorded spending.'
              : 'Spending exceeded recorded income this month.',
          body:
              'Cash flow describes this month’s activity. To see how much you have now, check your balances.',
          actionLabel: widget.onCheckBalances != null
              ? 'Check your balances →'
              : null,
          onActionTap: widget.onCheckBalances,
          isCaution: !incomeCovered,
          expression: incomeCovered
              ? CompanionExpression.confirmed
              : CompanionExpression.shortfall,
        ),
        const SizedBox(height: 28),

        // 2. DYNAMIC 7 / 14-DAY CASH-FLOW FORECAST SECTION (§3.1.4)
        Text(
          'Cash-Flow Forecast',
          style: LedgerTypography.serif(fontSize: 23),
        ),
        const SizedBox(height: 4),
        const Text(
          'Projected balances from your real spending burn rate.',
          style: TextStyle(
            fontSize: 12.5,
            color: LedgerColors.secondaryText,
          ),
        ),
        const SizedBox(height: 14),

        // 7-Day vs 14-Day Switcher
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: LedgerColors.guidance,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: _HorizonButton(
                  label: '7-Day Outlook',
                  selected: _horizonDays == 7,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _horizonDays = 7);
                  },
                ),
              ),
              Expanded(
                child: _HorizonButton(
                  label: '14-Day Outlook',
                  selected: _horizonDays == 14,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _horizonDays = 14);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Shortfall Risk Alert Banner
        _ShortfallAlertBanner(
          forecast: forecast,
          atRisk: atRisk,
          currency: currency,
          hidden: hidden,
          onReallocate: () => showTransferEnvelopeSheet(context),
          onSpendingCheck: () => showSpendingCheckSheet(context),
        ),
        const SizedBox(height: 14),

        // Deep Royal Indigo Forecast Area Chart Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E293B), Color(0xFF283593)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'PROJECTED DAY-$_horizonDays TOTAL',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: LedgerColors.reserve,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Burn: ${formatCurrency(forecast.totalDailyBurnRate, currency: currency, hidden: hidden, compact: true)}/day',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    flex: 3,
                    child: Text(
                      formatCurrency(
                        forecast.projectedEndTotalBalance,
                        currency: currency,
                        hidden: hidden,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerTypography.figure(
                        fontSize: 26,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 2,
                    child: Text(
                      'from ${formatCurrency(forecast.currentTotalBalance, currency: currency, hidden: hidden, compact: true)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFAEC5BC),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 140,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ForecastAreaChartPainter(
                    points: forecast.totalPoints,
                    hasShortfall: forecast.hasAnyShortfall,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _axisLabels(forecast.totalPoints)
                    .map(
                      (lbl) => Flexible(
                        child: Text(
                          lbl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFAEC5BC),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          'Envelope forecast breakdown',
          style: LedgerTypography.serif(fontSize: 20),
        ),
        const SizedBox(height: 10),

        for (final ef in forecast.envelopeForecasts) ...[
          _EnvelopeForecastCard(
            forecast: ef,
            horizonDays: _horizonDays,
            currency: currency,
            hidden: hidden,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  List<String> _axisLabels(List<ForecastDayPoint> points) {
    if (points.length <= 8) {
      return points.map((p) => p.shortLabel).toList();
    }
    return [
      points.first.shortLabel,
      points[3].shortLabel,
      points[7].shortLabel,
      points[10].shortLabel,
      points.last.shortLabel,
    ];
  }
}

class _CashFlowLedgerRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _CashFlowLedgerRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                color: LedgerColors.text,
              ),
            ),
          ),
          Text(
            value,
            style: LedgerTypography.figure(
              fontSize: 15,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _CashFlowBarRow extends StatelessWidget {
  final String label;
  final double fraction;
  final Color color;

  const _CashFlowBarRow({
    required this.label,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: LedgerColors.secondaryText,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final barWidth = fraction <= 0
                  ? 4.0
                  : math.max(12.0, constraints.maxWidth * fraction);
              return Align(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: barWidth,
                  height: 16,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HorizonButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HorizonButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? LedgerColors.primaryAction : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? LedgerColors.field : LedgerColors.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortfallAlertBanner extends StatelessWidget {
  final CashFlowForecastSummary forecast;
  final List<EnvelopeForecast> atRisk;
  final String currency;
  final bool hidden;
  final VoidCallback onReallocate;
  final VoidCallback onSpendingCheck;

  const _ShortfallAlertBanner({
    required this.forecast,
    required this.atRisk,
    required this.currency,
    required this.hidden,
    required this.onReallocate,
    required this.onSpendingCheck,
  });

  @override
  Widget build(BuildContext context) {
    final hasShortfall = forecast.hasAnyShortfall;
    final hasTight = atRisk.isNotEmpty;

    final Color bg;
    final Color border;
    final Color fg;
    final Color iconColor;
    final IconData icon;
    final String title;
    final String message;

    if (hasShortfall) {
      final first = atRisk.firstWhere((e) => e.hasShortfallRisk);
      bg = LedgerColors.cautionSurface;
      border = LedgerColors.cautionBorder;
      fg = LedgerColors.text;
      iconColor = LedgerColors.shortfall;
      icon = Icons.warning_amber_rounded;
      title = 'Shortfall Alert — ${first.envelope.name}';
      message =
          'At ${formatCurrency(first.dailyBurnRate, currency: currency, hidden: hidden)}/day burn rate, "${first.envelope.name}" is projected to run out by Day ${first.shortfallDay}.';
    } else if (hasTight) {
      final first = atRisk.first;
      bg = LedgerColors.cautionSurface;
      border = LedgerColors.cautionBorder;
      fg = LedgerColors.text;
      iconColor = const Color(0xFFB36C24);
      icon = Icons.info_outline_rounded;
      title = 'Tight Buffer — ${first.envelope.name}';
      message =
          '"${first.envelope.name}" may dip below 15% of its target within ${forecast.horizonDays} days. Run a Spending Check before large purchases.';
    } else {
      bg = LedgerColors.guidance;
      border = LedgerColors.guidanceBorder;
      fg = LedgerColors.text;
      iconColor = LedgerColors.primaryAction;
      icon = Icons.verified_rounded;
      title = 'All Envelopes Healthy (${forecast.horizonDays} Days)';
      message =
          'No shortfall detected across your ${forecast.envelopeForecasts.length} envelopes at your current spending pace.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            message,
            style: const TextStyle(
              color: LedgerColors.secondaryText,
              fontSize: 12.5,
              height: 1.38,
            ),
          ),
          if (hasShortfall || hasTight) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReallocate,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: LedgerColors.field,
                      foregroundColor: LedgerColors.text,
                      side: BorderSide(color: border),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Move budget',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onSpendingCheck,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: iconColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Spending Check',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EnvelopeForecastCard extends StatelessWidget {
  final EnvelopeForecast forecast;
  final int horizonDays;
  final String currency;
  final bool hidden;

  const _EnvelopeForecastCard({
    required this.forecast,
    required this.horizonDays,
    required this.currency,
    required this.hidden,
  });

  @override
  Widget build(BuildContext context) {
    final env = forecast.envelope;
    final Color badgeBg;
    final Color badgeFg;
    final String badgeText;

    if (forecast.hasShortfallRisk) {
      badgeBg = LedgerColors.cautionSurface;
      badgeFg = LedgerColors.shortfall;
      badgeText = 'Shortfall Day ${forecast.shortfallDay}';
    } else if (forecast.isTight) {
      badgeBg = LedgerColors.cautionSurface;
      badgeFg = const Color(0xFFB36C24);
      badgeText = 'Tight Buffer';
    } else {
      badgeBg = LedgerColors.guidance;
      badgeFg = LedgerColors.primaryAction;
      badgeText = 'Healthy';
    }

    final projectedRatio = env.targetAllocation > 0
        ? (forecast.projectedEndBalance / env.targetAllocation).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LedgerColors.field,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LedgerColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: env.accentColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      env.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: LedgerColors.text,
                      ),
                    ),
                    Text(
                      forecast.dailyBurnRate > 0
                          ? 'Est. burn: ${formatCurrency(forecast.dailyBurnRate, currency: currency, hidden: hidden)}/day'
                          : 'Protected reserve (zero daily burn)',
                      style: const TextStyle(
                        fontSize: 11,
                        color: LedgerColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Now: ${formatCurrency(env.currentBalance, currency: currency, hidden: hidden)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: LedgerColors.secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Day $horizonDays: ${formatCurrency(forecast.projectedEndBalance, currency: currency, hidden: hidden)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LedgerTypography.figure(
                    fontSize: 12.5,
                    color: forecast.projectedEndBalance < 0
                        ? LedgerColors.shortfall
                        : LedgerColors.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: projectedRatio,
              minHeight: 5,
              backgroundColor: LedgerColors.page,
              valueColor: AlwaysStoppedAnimation<Color>(
                forecast.hasShortfallRisk
                    ? LedgerColors.shortfall
                    : env.accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastAreaChartPainter extends CustomPainter {
  final List<ForecastDayPoint> points;
  final bool hasShortfall;

  const _ForecastAreaChartPainter({
    required this.points,
    required this.hasShortfall,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final values = points.map((p) => p.projectedBalance).toList();
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final lowerBound = math.min(0.0, minVal);
    final upperBound =
        maxVal <= lowerBound ? lowerBound + 1000.0 : maxVal * 1.08;
    final range = upperBound - lowerBound;

    const padTop = 10.0;
    const padBottom = 10.0;
    final chartH = size.height - padTop - padBottom;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1.0;
    for (int i = 0; i <= 3; i++) {
      final y = padTop + (chartH * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final norm =
          ((points[i].projectedBalance - lowerBound) / range).clamp(0.0, 1.0);
      final y = padTop + chartH * (1.0 - norm);
      coords.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final curr = coords[i];
      final next = coords[i + 1];
      final midX = (curr.dx + next.dx) / 2;
      linePath.cubicTo(midX, curr.dy, midX, next.dy, next.dx, next.dy);
    }

    final accent =
        hasShortfall ? const Color(0xFFF87171) : const Color(0xFF818CF8);
    final areaPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.36),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(areaPath, areaPaint);

    final strokePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(linePath, strokePaint);

    final dotFill = Paint()..color = Colors.white;
    final dotStroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (final pt in [coords.first, coords.last]) {
      canvas.drawCircle(pt, 4.5, dotFill);
      canvas.drawCircle(pt, 4.5, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _ForecastAreaChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.hasShortfall != hasShortfall;
  }
}
