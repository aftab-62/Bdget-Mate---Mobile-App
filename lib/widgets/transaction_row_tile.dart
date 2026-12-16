import 'package:flutter/material.dart';
import '../models/budget_models.dart';
import '../services/budget_controller.dart';
import '../theme/app_theme.dart';

/// Flagship 2-line Fintech transaction row used consistently across Home
/// Recent Activity and the History tab — crisp icon badge, clean non-cluttered
/// title + optional source pill, category/date subtitle, and bold tabular amount.
class FintechTransactionTile extends StatelessWidget {
  final BudgetTransaction tx;
  final String currency;
  final bool hidden;
  final VoidCallback onTap;

  const FintechTransactionTile({
    super.key,
    required this.tx,
    required this.currency,
    required this.hidden,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final controller = BudgetController.instance;
    final visual = _resolveVisual(controller);

    final String sign;
    final Color amountColor;
    if (tx.isNeutralMove) {
      sign = '';
      amountColor = LedgerColors.secondaryText;
    } else if (tx.isIncome) {
      sign = '+';
      amountColor = LedgerColors.incomeGreen;
    } else {
      sign = '-';
      amountColor = LedgerColors.text;
    }

    final subtitle = _buildSubtitle(controller);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
        child: Row(
          children: [
            // Soft tinted type/envelope icon badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: visual.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                visual.icon,
                size: 19,
                color: visual.fg,
              ),
            ),
            const SizedBox(width: 12),

            // 2-line Title & Subtitle (badge tucked cleanly in subtitle for zero narrow-screen overflow)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: LedgerColors.text,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    visual.badge != null
                        ? '${visual.badge} · $subtitle'
                        : subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: LedgerColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Right-aligned crisp tabular amount + subtle chevron
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sign${formatCurrency(tx.amount, currency: currency, hidden: hidden)}',
                  style: LedgerTypography.figure(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.shortLedgerDate,
                  style: const TextStyle(
                    fontSize: 11,
                    color: LedgerColors.mutedText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _buildSubtitle(BudgetController controller) {
    if (tx.recipient != null && tx.recipient!.isNotEmpty) {
      return '${tx.category} · ${tx.recipient}';
    }
    if (tx.source == TransactionSource.openingBalance) {
      return 'Opening balance · ${tx.category}';
    }
    if (tx.source == TransactionSource.accountTransfer) {
      return tx.category;
    }
    if (tx.source == TransactionSource.transfer) {
      return tx.category;
    }
    if (tx.accountId != null) {
      final accName = controller.accountById(tx.accountId!).name;
      if (accName != tx.category) {
        return '${tx.category} · $accName';
      }
    }
    return tx.category;
  }

  ({IconData icon, Color fg, Color bg, String? badge}) _resolveVisual(
    BudgetController controller,
  ) {
    switch (tx.source) {
      case TransactionSource.ocrReceipt:
        return (
          icon: Icons.document_scanner_rounded,
          fg: LedgerColors.primaryAction,
          bg: LedgerColors.guidance,
          badge: 'OCR',
        );
      case TransactionSource.autoSplit:
        return (
          icon: Icons.south_west_rounded,
          fg: LedgerColors.incomeGreen,
          bg: const Color(0xFFECFDF5),
          badge: 'Split',
        );
      case TransactionSource.accountTransfer:
        return (
          icon: Icons.swap_horiz_rounded,
          fg: LedgerColors.secondaryText,
          bg: const Color(0xFFF1F5F9),
          badge: 'Transfer',
        );
      case TransactionSource.transfer:
        return (
          icon: Icons.compare_arrows_rounded,
          fg: LedgerColors.primaryAction,
          bg: LedgerColors.guidance,
          badge: 'Move',
        );
      case TransactionSource.openingBalance:
        return (
          icon: Icons.account_balance_rounded,
          fg: LedgerColors.savings,
          bg: const Color(0xFFEFF6FF),
          badge: 'Opening',
        );
      case TransactionSource.manual:
        if (tx.isIncome) {
          return (
            icon: Icons.south_west_rounded,
            fg: LedgerColors.incomeGreen,
            bg: const Color(0xFFECFDF5),
            badge: null,
          );
        }
        final matchingEnv = controller.envelopes.where(
          (e) => e.id == tx.envelopeId,
        );
        if (matchingEnv.isNotEmpty) {
          final env = matchingEnv.first;
          return (
            icon: env.icon,
            fg: env.accentColor,
            bg: env.accentColor.withValues(alpha: 0.12),
            badge: null,
          );
        }
        return (
          icon: Icons.north_east_rounded,
          fg: LedgerColors.secondaryText,
          bg: const Color(0xFFF1F5F9),
          badge: null,
        );
    }
  }
}
