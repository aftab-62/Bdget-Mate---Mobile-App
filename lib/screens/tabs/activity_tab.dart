import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/budget_models.dart';
import '../../services/budget_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/budget_action_sheets.dart';
import '../../widgets/transaction_row_tile.dart';

/// Ledger History tab matching `09/History.png`:
/// - `MONTH YEAR / PKR` + Serif "History"
/// - "Newest first. Transfers and budget moves stay out of earnings and expenses."
/// - Search + Ledger filter chips + hairline-divided chronological ledger entries.
class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _typeFilter = 'all'; // all, income, expense, moves, ocr
  String? _envelopeFilter;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<BudgetTransaction> _filteredTransactions(List<BudgetTransaction> all) {
    final query = _searchCtrl.text.trim().toLowerCase();

    return all.where((tx) {
      if (_typeFilter == 'income' && (!tx.isIncome || tx.isNeutralMove)) {
        return false;
      }
      if (_typeFilter == 'expense' && (tx.isIncome || tx.isNeutralMove)) {
        return false;
      }
      if (_typeFilter == 'moves' && !tx.isNeutralMove) return false;
      if (_typeFilter == 'ocr' && tx.source != TransactionSource.ocrReceipt) {
        return false;
      }

      if (_envelopeFilter != null) {
        final matchesDirect = tx.envelopeId == _envelopeFilter;
        final matchesSplit =
            tx.allocationBreakdown?.containsKey(_envelopeFilter) == true;
        if (!matchesDirect && !matchesSplit) return false;
      }

      if (query.isNotEmpty) {
        final haystack =
            '${tx.title} ${tx.category} ${tx.recipient ?? ''} ${tx.note ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final controller = BudgetController.instance;
    final filtered = _filteredTransactions(controller.transactions);
    final hidden = controller.hideBalances;
    final currency = controller.currency;

    final totalIn = filtered
        .where((t) => t.isIncome && !t.isNeutralMove)
        .fold<double>(0.0, (s, t) => s + t.amount);
    final totalOut = filtered
        .where((t) => !t.isIncome && !t.isNeutralMove)
        .fold<double>(0.0, (s, t) => s + t.amount);

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: [
        Text(
          formatLedgerPeriod(currency),
          style: LedgerTypography.periodMeta(),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                'History',
                style: LedgerTypography.serif(fontSize: 32, height: 1.1),
              ),
            ),
            TextButton.icon(
              onPressed: () => showAddExpenseSheet(context),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text(
                'Expense',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                backgroundColor: LedgerColors.primaryAction,
                foregroundColor: LedgerColors.field,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Newest first. Transfers and budget moves stay out of earnings and expenses.',
          style: TextStyle(
            fontSize: 13,
            color: LedgerColors.secondaryText,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),

        // Search input
        Container(
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: LedgerColors.divider),
          ),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search entry, envelope, account...',
              hintStyle: const TextStyle(
                color: AppColors.hintText,
                fontSize: 13.5,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: LedgerColors.secondaryText,
              ),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Primary Type Filter Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipPill(
                label: 'All',
                selected: _typeFilter == 'all',
                onTap: () => setState(() => _typeFilter = 'all'),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: 'Income',
                selected: _typeFilter == 'income',
                onTap: () => setState(() => _typeFilter = 'income'),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: 'Expenses',
                selected: _typeFilter == 'expense',
                onTap: () => setState(() => _typeFilter = 'expense'),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: 'Moves',
                selected: _typeFilter == 'moves',
                onTap: () => setState(() => _typeFilter = 'moves'),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: 'OCR Receipts',
                selected: _typeFilter == 'ocr',
                onTap: () => setState(() => _typeFilter = 'ocr'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Envelope Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipPill(
                label: 'All Envelopes',
                selected: _envelopeFilter == null,
                compact: true,
                onTap: () => setState(() => _envelopeFilter = null),
              ),
              for (final env in controller.envelopes) ...[
                const SizedBox(width: 6),
                _FilterChipPill(
                  label: env.name,
                  selected: _envelopeFilter == env.id,
                  compact: true,
                  onTap: () => setState(() {
                    _envelopeFilter = _envelopeFilter == env.id ? null : env.id;
                  }),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Clean Ledger Inflow / Outflow Summary Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: LedgerColors.guidance,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LedgerColors.guidanceBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Inflow',
                      style: TextStyle(
                        color: LedgerColors.secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '+${formatCurrency(totalIn, currency: currency, hidden: hidden)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerTypography.figure(
                        fontSize: 14,
                        color: LedgerColors.incomeGreen,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: LedgerColors.divider,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Outflow',
                      style: TextStyle(
                        color: LedgerColors.secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '-${formatCurrency(totalOut, currency: currency, hidden: hidden)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerTypography.figure(
                        fontSize: 14,
                        color: LedgerColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: LedgerColors.field,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${filtered.length}',
                  style: LedgerTypography.figure(
                    fontSize: 12,
                    color: LedgerColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Flagship Grouped Fintech Transaction Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LedgerColors.divider),
          ),
          child: filtered.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 32,
                        color: LedgerColors.mutedText,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'No matching entries.',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: LedgerColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _typeFilter = 'all';
                            _envelopeFilter = null;
                          });
                        },
                        child: const Text(
                          'Reset Filters',
                          style: TextStyle(
                            color: LedgerColors.primaryAction,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final tx in filtered) ...[
                      FintechTransactionTile(
                        tx: tx,
                        currency: currency,
                        hidden: hidden,
                        onTap: () => showTransactionDetailSheet(context, tx),
                      ),
                      if (tx != filtered.last)
                        const Divider(color: LedgerColors.divider),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.selected,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 11 : 13,
          vertical: compact ? 6 : 7,
        ),
        decoration: BoxDecoration(
          color: selected ? LedgerColors.primaryAction : LedgerColors.field,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? LedgerColors.primaryAction : LedgerColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: compact ? 11.5 : 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? LedgerColors.field : LedgerColors.text,
          ),
        ),
      ),
    );
  }
}
