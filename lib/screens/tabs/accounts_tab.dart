import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/budget_models.dart';
import '../../services/budget_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/budget_action_sheets.dart';

/// Dedicated Accounts tab matching `04/Accounts.png`:
/// - `MONTH YEAR / PKR` + Serif "Accounts" + "Where your money is held."
/// - Hairline-separated Account balances ledger + soft-mint "Transfer money" CTA
/// - Inline white "Add an account" card ("Opening money goes to unallocated
///   funds and stays out of earned income.")
class AccountsTab extends StatefulWidget {
  const AccountsTab({super.key});

  @override
  State<AccountsTab> createState() => _AccountsTabState();
}

class _AccountsTabState extends State<AccountsTab> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _openingCtrl = TextEditingController(text: '0');
  String? _errorMsg;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _openingCtrl.dispose();
    super.dispose();
  }

  void _handleAddAccount() {
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _errorMsg = 'Please enter an account name (2+ chars).');
      return;
    }

    final opening = double.tryParse(_openingCtrl.text.trim()) ?? 0.0;
    if (opening < 0) {
      setState(() => _errorMsg = 'Opening balance cannot be negative.');
      return;
    }

    HapticFeedback.lightImpact();
    BudgetController.instance.addAccount(
      name: name,
      openingBalance: opening,
    );
    _nameCtrl.clear();
    _openingCtrl.text = '0';
    setState(() => _errorMsg = null);
    showBudgetToast(context, 'Added "$name" account.');
  }

  @override
  Widget build(BuildContext context) {
    final controller = BudgetController.instance;
    final currency = controller.currency;
    final hidden = controller.hideBalances;
    final accounts = controller.accounts;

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
          'Accounts',
          style: LedgerTypography.serif(fontSize: 32, height: 1.1),
        ),
        const SizedBox(height: 6),
        const Text(
          'Where your money is held.',
          style: TextStyle(
            fontSize: 13.5,
            color: LedgerColors.secondaryText,
          ),
        ),
        const SizedBox(height: 22),

        // Crisp White Account Balances Card (`Web/Accounts.png`)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LedgerColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      'Account balances',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerTypography.serif(fontSize: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currency,
                    style: LedgerTypography.periodMeta(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(color: LedgerColors.divider),
              if (accounts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No accounts yet.',
                    style: TextStyle(
                      color: LedgerColors.secondaryText,
                      fontSize: 13.5,
                    ),
                  ),
                )
              else
                for (final acc in accounts) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: acc.name.toLowerCase().contains('bank')
                                ? LedgerColors.guidance
                                : const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            acc.name.toLowerCase().contains('bank')
                                ? Icons.account_balance_rounded
                                : Icons.account_balance_wallet_rounded,
                            size: 18,
                            color: acc.name.toLowerCase().contains('bank')
                                ? LedgerColors.primaryAction
                                : LedgerColors.family,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                acc.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  color: LedgerColors.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Text(
                                'Available balance',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: LedgerColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatCurrency(
                            acc.balance,
                            currency: currency,
                            hidden: hidden,
                          ),
                          style: LedgerTypography.figure(
                            fontSize: 14.5,
                            color: acc.isOverdrawn
                                ? LedgerColors.shortfall
                                : LedgerColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (acc != accounts.last)
                    const Divider(color: LedgerColors.divider),
                ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => showTransferAccountsSheet(context),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text(
                    'Transfer money',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: LedgerColors.guidance,
                    foregroundColor: LedgerColors.primaryAction,
                    side: const BorderSide(color: LedgerColors.guidanceBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Crisp White "Add an account" Card (`04/Accounts.png`)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: LedgerColors.divider.withValues(alpha: 0.8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add an account',
                style: LedgerTypography.serif(fontSize: 23),
              ),
              const SizedBox(height: 16),

              const Text(
                'Account name',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: LedgerColors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() => _errorMsg = null),
                decoration: InputDecoration(
                  hintText: 'Mobile wallet',
                  hintStyle: const TextStyle(
                    color: AppColors.hintText,
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: LedgerColors.field,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: LedgerColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: LedgerColors.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: LedgerColors.primaryAction,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'Opening balance ($currency)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: LedgerColors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _openingCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() => _errorMsg = null),
                decoration: InputDecoration(
                  hintText: '0.00',
                  hintStyle: const TextStyle(
                    color: AppColors.hintText,
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: LedgerColors.field,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: LedgerColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: LedgerColors.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: LedgerColors.primaryAction,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Opening money goes to unallocated funds and stays out of earned income.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: LedgerColors.secondaryText,
                  height: 1.4,
                ),
              ),

              if (_errorMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMsg!,
                  style: const TextStyle(
                    color: LedgerColors.shortfall,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: _handleAddAccount,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LedgerColors.primaryAction,
                  foregroundColor: LedgerColors.field,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Add account',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
