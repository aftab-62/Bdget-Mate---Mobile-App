import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/budget_models.dart';
import '../services/budget_controller.dart';
import '../services/expense_categorizer.dart';
import '../services/receipt_ocr_service.dart';
import '../theme/app_theme.dart';
import 'slate_logo.dart';

/// Disposes modal [TextEditingController]s safely when the bottom-sheet widget
/// actually unmounts AFTER its dismiss animation finishes.
class ModalControllerScope extends StatefulWidget {
  final List<TextEditingController> controllers;
  final Widget child;

  const ModalControllerScope({
    super.key,
    required this.controllers,
    required this.child,
  });

  @override
  State<ModalControllerScope> createState() => _ModalControllerScopeState();
}

class _ModalControllerScopeState extends State<ModalControllerScope> {
  @override
  void dispose() {
    for (final c in widget.controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Shows the Ledger deep-forest confirmation toast across Budget Mate actions.
void showBudgetToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? LedgerColors.shortfall : LedgerColors.text,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
}

Widget _sheetHandle() {
  return Center(
    child: Container(
      width: 38,
      height: 4,
      decoration: BoxDecoration(
        color: LedgerColors.divider,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

InputDecoration _ledgerInputDecoration({
  required String hint,
  String? prefixText,
  IconData? prefixIcon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.hintText, fontSize: 14),
    prefixText: prefixText,
    prefixStyle: const TextStyle(
      color: LedgerColors.text,
      fontWeight: FontWeight.w700,
      fontSize: 14,
    ),
    prefixIcon: prefixIcon != null
        ? Icon(prefixIcon, size: 18, color: LedgerColors.secondaryText)
        : null,
    filled: true,
    fillColor: LedgerColors.field,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: LedgerColors.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: LedgerColors.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(
        color: LedgerColors.primaryAction,
        width: 1.5,
      ),
    ),
  );
}

Widget _fieldLabel(String text) {
  return Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: LedgerColors.text,
    ),
  );
}

Widget _dropdownBox({required Widget child}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: LedgerColors.field,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: LedgerColors.inputBorder),
    ),
    child: DropdownButtonHideUnderline(child: child),
  );
}

// ============================================================================
// 1. RECORD INCOME & LIVE ALLOCATION PREVIEW (`07/Record income.png`)
// ============================================================================

Future<void> showAddIncomeSheet(BuildContext context) async {
  HapticFeedback.lightImpact();
  final controller = BudgetController.instance;
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  String selectedSourceId = controller.incomeSources.first.id;
  String selectedAccountId = controller.primaryAccount.id;
  bool autoSplit = true;
  String? errorMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ModalControllerScope(
        controllers: [amountCtrl, noteCtrl],
        child: StatefulBuilder(
          builder: (context, setModalState) {
            final selectedSource = controller.sourceById(selectedSourceId);
            final parsedAmount = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
            final splitPreview = autoSplit && parsedAmount > 0
                ? controller.previewIncomeSplit(
                    parsedAmount,
                    incomeSourceId: selectedSourceId,
                  )
                : <String, double>{};
            final allocatedSum =
                splitPreview.values.fold<double>(0.0, (s, v) => s + v);
            final unallocatedRemainder =
                (parsedAmount - allocatedSum).clamp(0.0, parsedAmount);

            return SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    Text(
                      formatLedgerPeriod(controller.currency),
                      style: LedgerTypography.periodMeta(),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Record income',
                      style: LedgerTypography.serif(fontSize: 28),
                    ),
                    const SizedBox(height: 16),

                    // White Ledger Form Card
                    Container(
                      padding: const EdgeInsets.all(18),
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
                          _fieldLabel('Amount (${controller.currency})'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) =>
                                setModalState(() => errorMsg = null),
                            decoration: _ledgerInputDecoration(
                              hint: '80,000.00',
                              prefixText: '${controller.currency} ',
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('Income source'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: selectedSourceId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.incomeSources.map((src) {
                                return DropdownMenuItem<String>(
                                  value: src.id,
                                  child: Text(
                                    src.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => selectedSourceId = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('Received in'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: selectedAccountId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.accounts.map((acc) {
                                return DropdownMenuItem<String>(
                                  value: acc.id,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          acc.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: LedgerColors.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        formatCurrency(
                                          acc.balance,
                                          currency: controller.currency,
                                          includeCurrency: false,
                                        ),
                                        style: LedgerTypography.figure(
                                          fontSize: 12.5,
                                          color: LedgerColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => selectedAccountId = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('Note (optional)'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: noteCtrl,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _ledgerInputDecoration(
                              hint: 'e.g. December salary',
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Auto-split switch
                          Row(
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Auto-split by allocation rules',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: LedgerColors.text,
                                      ),
                                    ),
                                    Text(
                                      'Turn off to hold entire amount in Unallocated',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: LedgerColors.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: autoSplit,
                                activeTrackColor: LedgerColors.primaryAction,
                                activeThumbColor: Colors.white,
                                onChanged: (v) =>
                                    setModalState(() => autoSplit = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // "Where it goes" section matching `07/Record income.png`
                    if (autoSplit) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Where it goes',
                        style: LedgerTypography.serif(fontSize: 21),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Your chosen source (${selectedSource.name}) determines the split.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: LedgerColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Divider(color: LedgerColors.divider),
                      for (final env in controller.envelopes)
                        if ((selectedSource.sharesByEnvelopeId[env.id] ?? 0) >
                            0) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    env.name,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                ),
                                Text(
                                  parsedAmount > 0
                                      ? '+${formatCurrency(splitPreview[env.id] ?? 0, currency: controller.currency)}'
                                      : '${(selectedSource.sharesByEnvelopeId[env.id] ?? 0).round()}%',
                                  style: LedgerTypography.figure(
                                    fontSize: 13.5,
                                    color: parsedAmount > 0
                                        ? LedgerColors.incomeGreen
                                        : LedgerColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(color: LedgerColors.divider),
                        ],
                      if (parsedAmount > 0 && unallocatedRemainder > 0.01) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Unallocated',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: LedgerColors.secondaryText,
                                  ),
                                ),
                              ),
                              Text(
                                '+${formatCurrency(unallocatedRemainder, currency: controller.currency)}',
                                style: LedgerTypography.figure(
                                  fontSize: 13.5,
                                  color: LedgerColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(color: LedgerColors.divider),
                      ],
                    ],

                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text.trim());
                          if (amt == null || amt <= 0) {
                            setModalState(
                              () => errorMsg =
                                  'Please enter a valid income amount.',
                            );
                            return;
                          }
                          final noteText = noteCtrl.text.trim();
                          controller.recordIncome(
                            amount: amt,
                            sourceTitle: noteText.isNotEmpty
                                ? noteText
                                : selectedSource.name,
                            autoSplit: autoSplit,
                            accountId: selectedAccountId,
                            incomeSourceId: selectedSourceId,
                            note: noteText,
                          );
                          Navigator.of(sheetContext).pop();
                          showBudgetToast(
                            context,
                            autoSplit
                                ? '${formatCurrency(amt, currency: controller.currency)} recorded & split across envelopes.'
                                : '${formatCurrency(amt, currency: controller.currency)} added to Unallocated funds.',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LedgerColors.primaryAction,
                          foregroundColor: LedgerColors.field,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          autoSplit
                              ? 'Record income'
                              : 'Add to Unallocated',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

// ============================================================================
// 2. RECORD EXPENSE + AUTO-CATEGORIZER (`08/Record expense.png`)
// ============================================================================

Future<void> showAddExpenseSheet(
  BuildContext context, {
  String? initialEnvelopeId,
  String? initialAccountId,
  String? initialTitle,
  double? initialAmount,
  bool isFamilySupportMode = false,
}) async {
  HapticFeedback.lightImpact();
  final controller = BudgetController.instance;
  final titleCtrl = TextEditingController(text: initialTitle ?? '');
  final amountCtrl = TextEditingController(
    text: initialAmount != null && initialAmount > 0
        ? initialAmount.toStringAsFixed(0)
        : '',
  );
  final noteCtrl = TextEditingController();

  String selectedEnvelopeId = initialEnvelopeId ??
      (isFamilySupportMode ? 'env_family' : controller.envelopes.first.id);
  String selectedAccountId = initialAccountId ?? controller.primaryAccount.id;
  bool userOverrodeEnvelope = initialEnvelopeId != null || isFamilySupportMode;
  CategorizationSuggestion? liveSuggestion = initialTitle != null
      ? ExpenseCategorizer.suggest(
          initialTitle,
          availableEnvelopes: controller.envelopes,
        )
      : null;
  String selectedRecipient = 'Parents';
  String? errorMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ModalControllerScope(
        controllers: [titleCtrl, amountCtrl, noteCtrl],
        child: StatefulBuilder(
          builder: (context, setModalState) {
            final targetEnv = controller.envelopeById(selectedEnvelopeId);
            final targetAcc = controller.accountById(selectedAccountId);
            final parsedAmt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
            final projectedEnvRem = targetEnv.currentBalance - parsedAmt;
            final projectedAccRem = targetAcc.balance - parsedAmt;
            final isOverdraft =
                parsedAmt > 0 && (projectedEnvRem < 0 || projectedAccRem < 0);

            return SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    Text(
                      formatLedgerPeriod(controller.currency),
                      style: LedgerTypography.periodMeta(),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isFamilySupportMode
                          ? 'Log Family Support'
                          : 'Record expense',
                      style: LedgerTypography.serif(fontSize: 28),
                    ),
                    const SizedBox(height: 14),

                    // Origami Bird tip matching `08/Record expense.png`
                    if (!isFamilySupportMode) ...[
                      LedgerGuidanceBanner(
                        title: 'Already paid?',
                        body:
                            'Record the actual amount, even if your envelope falls short. If you’re deciding whether to spend, try Spending Check.',
                        actionLabel: 'Open Spending Check →',
                        onActionTap: () {
                          Navigator.of(sheetContext).pop();
                          showSpendingCheckSheet(context);
                        },
                      ),
                      const SizedBox(height: 14),
                    ],

                    Container(
                      padding: const EdgeInsets.all(18),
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
                          _fieldLabel('Amount (${controller.currency})'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) =>
                                setModalState(() => errorMsg = null),
                            decoration: _ledgerInputDecoration(
                              hint: '5,000.00',
                              prefixText: '${controller.currency} ',
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel(
                            isFamilySupportMode
                                ? 'Purpose / Description'
                                : 'Description / Note',
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: titleCtrl,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (val) {
                              final suggestion = ExpenseCategorizer.suggest(
                                val,
                                availableEnvelopes: controller.envelopes,
                              );
                              setModalState(() {
                                errorMsg = null;
                                liveSuggestion = suggestion;
                                if (suggestion != null &&
                                    !userOverrodeEnvelope) {
                                  selectedEnvelopeId = suggestion.envelopeId;
                                }
                              });
                            },
                            decoration: _ledgerInputDecoration(
                              hint: isFamilySupportMode
                                  ? 'e.g. Parents allowance, Tuition fee'
                                  : 'e.g. Groceries, LESCO Bill, Mom Transfer',
                            ),
                          ),

                          if (liveSuggestion != null &&
                              !isFamilySupportMode) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: LedgerColors.guidance,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: LedgerColors.guidanceBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.auto_fix_high_rounded,
                                    size: 15,
                                    color: LedgerColors.primaryAction,
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      'Auto-categorized: ${liveSuggestion!.envelopeName} • ${liveSuggestion!.reason} (${(liveSuggestion!.confidence * 100).round()}%)',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: LedgerColors.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),

                          _fieldLabel('Payment account'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: selectedAccountId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.accounts.map((acc) {
                                return DropdownMenuItem<String>(
                                  value: acc.id,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          acc.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: LedgerColors.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        formatCurrency(
                                          acc.balance,
                                          currency: controller.currency,
                                          includeCurrency: false,
                                        ),
                                        style: LedgerTypography.figure(
                                          fontSize: 12.5,
                                          color: LedgerColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => selectedAccountId = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('Budget envelope'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: selectedEnvelopeId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.envelopes.map((env) {
                                return DropdownMenuItem<String>(
                                  value: env.id,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          env.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: LedgerColors.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        formatCurrency(
                                          env.currentBalance,
                                          currency: controller.currency,
                                          includeCurrency: false,
                                        ),
                                        style: LedgerTypography.figure(
                                          fontSize: 12.5,
                                          color: LedgerColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    selectedEnvelopeId = v;
                                    userOverrodeEnvelope = true;
                                  });
                                }
                              },
                            ),
                          ),

                          if (selectedEnvelopeId == 'env_family') ...[
                            const SizedBox(height: 14),
                            _fieldLabel('Family recipient'),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                'Parents',
                                'Household',
                                'Education',
                                'Medical',
                                'Sibling',
                              ].map((rec) {
                                final active = selectedRecipient == rec;
                                return ChoiceChip(
                                  label: Text(rec),
                                  selected: active,
                                  showCheckmark: false,
                                  selectedColor: LedgerColors.family,
                                  backgroundColor: LedgerColors.page,
                                  labelStyle: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: active
                                        ? Colors.white
                                        : LedgerColors.text,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side: BorderSide(
                                      color: active
                                          ? LedgerColors.family
                                          : LedgerColors.divider,
                                    ),
                                  ),
                                  onSelected: (_) => setModalState(
                                    () => selectedRecipient = rec,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],

                          const SizedBox(height: 14),
                          _fieldLabel('Extra note (optional)'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: noteCtrl,
                            decoration: _ledgerInputDecoration(
                              hint: 'Optional details',
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (parsedAmt > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isOverdraft
                              ? LedgerColors.cautionSurface
                              : LedgerColors.guidance,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isOverdraft
                                ? LedgerColors.cautionBorder
                                : LedgerColors.guidanceBorder,
                          ),
                        ),
                        child: Text(
                          isOverdraft
                              ? 'Heads up: ${projectedEnvRem < 0 ? '"${targetEnv.name}" short by ${formatCurrency(-projectedEnvRem, currency: controller.currency)}' : '"${targetAcc.name}" short by ${formatCurrency(-projectedAccRem, currency: controller.currency)}'}.'
                              : 'After expense: ${formatCurrency(projectedEnvRem, currency: controller.currency)} left in "${targetEnv.name}" · ${formatCurrency(projectedAccRem, currency: controller.currency)} in "${targetAcc.name}".',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isOverdraft
                                ? LedgerColors.shortfall
                                : LedgerColors.text,
                          ),
                        ),
                      ),
                    ],

                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final title = titleCtrl.text.trim();
                          final amt = double.tryParse(amountCtrl.text.trim());
                          if (amt == null || amt <= 0) {
                            setModalState(
                              () => errorMsg =
                                  'Please enter a valid expense amount.',
                            );
                            return;
                          }
                          if (title.isEmpty) {
                            setModalState(
                              () => errorMsg =
                                  'Please enter a description or vendor.',
                            );
                            return;
                          }
                          controller.recordExpense(
                            title: title,
                            amount: amt,
                            envelopeId: selectedEnvelopeId,
                            accountId: selectedAccountId,
                            recipient: selectedEnvelopeId == 'env_family'
                                ? selectedRecipient
                                : null,
                            note: noteCtrl.text,
                          );
                          Navigator.of(sheetContext).pop();
                          showBudgetToast(
                            context,
                            '${formatCurrency(amt, currency: controller.currency)} deducted from ${targetEnv.name}.',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LedgerColors.primaryAction,
                          foregroundColor: LedgerColors.field,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Record expense',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

// ============================================================================
// 3. SPENDING CHECK (`10/Spending Check.png` & `10m/Spending Check.png`)
// ============================================================================

Future<void> showSpendingCheckSheet(BuildContext context) async {
  HapticFeedback.lightImpact();
  final controller = BudgetController.instance;
  final amountCtrl = TextEditingController();
  String selectedAccountId = controller.accounts.length > 1
      ? controller.accounts.first.id
      : controller.primaryAccount.id;
  String selectedEnvelopeId = controller.envelopes.first.id;
  SpendingCheckDecision? decision;
  String? errorMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ModalControllerScope(
        controllers: [amountCtrl],
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 26,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    Text(
                      formatLedgerPeriod(controller.currency),
                      style: LedgerTypography.periodMeta(),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Spending Check',
                      style: LedgerTypography.serif(fontSize: 30),
                    ),
                    const SizedBox(height: 14),

                    // Crisp white form card matching `10m/Spending Check.png`
                    Container(
                      padding: const EdgeInsets.all(18),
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
                          _fieldLabel('Amount (${controller.currency})'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setModalState(() {
                              errorMsg = null;
                              decision = null;
                            }),
                            decoration: _ledgerInputDecoration(
                              hint: '2,500.00',
                              prefixText: '${controller.currency} ',
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('Payment account'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: selectedAccountId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.accounts.map((acc) {
                                return DropdownMenuItem<String>(
                                  value: acc.id,
                                  child: Text(
                                    '${acc.name}  ·  ${formatCurrency(acc.balance, currency: controller.currency, includeCurrency: false, includeDecimals: true)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    selectedAccountId = v;
                                    decision = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('Budget envelope'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: selectedEnvelopeId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.envelopes.map((env) {
                                return DropdownMenuItem<String>(
                                  value: env.id,
                                  child: Text(
                                    '${env.name}  ·  ${formatCurrency(env.currentBalance, currency: controller.currency, includeCurrency: false, includeDecimals: true)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    selectedEnvelopeId = v;
                                    decision = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No money moves when you check.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: LedgerColors.secondaryText,
                            ),
                          ),

                          if (errorMsg != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              errorMsg!,
                              style: const TextStyle(
                                color: LedgerColors.shortfall,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),

                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: () {
                                final amt =
                                    double.tryParse(amountCtrl.text.trim());
                                if (amt == null || amt <= 0) {
                                  setModalState(
                                    () => errorMsg =
                                        'Please enter a valid purchase amount.',
                                  );
                                  return;
                                }
                                HapticFeedback.lightImpact();
                                setModalState(() {
                                  decision = controller.evaluateSpendingCheck(
                                    envelopeId: selectedEnvelopeId,
                                    accountId: selectedAccountId,
                                    amount: amt,
                                  );
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: LedgerColors.primaryAction,
                                foregroundColor: LedgerColors.field,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Check spending',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Editorial Ledger Verdict Panel matching `10m/Spending Check.png`
                    if (decision != null) ...[
                      const SizedBox(height: 22),
                      _LedgerSpendingVerdict(
                        decision: decision!,
                        currency: controller.currency,
                        onRecordExpense: decision!.isAffordable
                            ? () {
                                final envId = decision!.envelope.id;
                                final accId = decision!.account?.id;
                                final amt = decision!.requestedAmount;
                                Navigator.of(sheetContext).pop();
                                showAddExpenseSheet(
                                  context,
                                  initialEnvelopeId: envId,
                                  initialAccountId: accId,
                                  initialAmount: amt,
                                );
                              }
                            : null,
                        onTransferFunds: decision!.isAccountShort
                            ? () {
                                Navigator.of(sheetContext).pop();
                                showTransferAccountsSheet(context);
                              }
                            : null,
                        onMoveBudget: decision!.isEnvelopeShort
                            ? () {
                                Navigator.of(sheetContext).pop();
                                showTransferEnvelopeSheet(context);
                              }
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

class _LedgerSpendingVerdict extends StatelessWidget {
  final SpendingCheckDecision decision;
  final String currency;
  final VoidCallback? onRecordExpense;
  final VoidCallback? onTransferFunds;
  final VoidCallback? onMoveBudget;

  const _LedgerSpendingVerdict({
    required this.decision,
    required this.currency,
    this.onRecordExpense,
    this.onTransferFunds,
    this.onMoveBudget,
  });

  @override
  Widget build(BuildContext context) {
    final envRem = decision.remainingAfterPurchase;
    final accRem = decision.accountRemainingAfterPurchase;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          decision.headline,
          style: LedgerTypography.serif(
            fontSize: 25,
            color: decision.status == SpendingDecisionStatus.deficit
                ? LedgerColors.text
                : LedgerColors.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'After a proposed payment of ${formatCurrency(decision.requestedAmount, currency: currency, includeDecimals: true)}',
          style: const TextStyle(
            fontSize: 13.5,
            color: LedgerColors.secondaryText,
          ),
        ),
        const SizedBox(height: 14),
        const Divider(color: LedgerColors.divider),

        // Envelope impact row
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Envelope',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: LedgerColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      decision.envelope.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: LedgerColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                envRem < 0
                    ? 'Short by ${formatCurrency(-envRem, currency: currency, includeCurrency: false, includeDecimals: true)}'
                    : 'Left ${formatCurrency(envRem, currency: currency, includeCurrency: false, includeDecimals: true)}',
                style: LedgerTypography.figure(
                  fontSize: 14.5,
                  color: envRem < 0
                      ? LedgerColors.shortfall
                      : LedgerColors.text,
                ),
              ),
            ],
          ),
        ),
        const Divider(color: LedgerColors.divider),

        // Account impact row
        if (decision.account != null && accRem != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Account',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: LedgerColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        decision.account!.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: LedgerColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  accRem < 0
                      ? 'Short by ${formatCurrency(-accRem, currency: currency, includeCurrency: false, includeDecimals: true)}'
                      : 'Left ${formatCurrency(accRem, currency: currency, includeCurrency: false, includeDecimals: true)}',
                  style: LedgerTypography.figure(
                    fontSize: 14.5,
                    color: accRem < 0
                        ? LedgerColors.shortfall
                        : LedgerColors.text,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: LedgerColors.divider),
        ],

        const SizedBox(height: 14),
        LedgerGuidanceBanner(
          title: 'What this means',
          body: decision.guidanceText.isNotEmpty
              ? decision.guidanceText
              : decision.explanation,
          isCaution: decision.status != SpendingDecisionStatus.safe,
          expression: decision.status == SpendingDecisionStatus.safe
              ? CompanionExpression.confirmed
              : CompanionExpression.shortfall,
          actionLabel: onRecordExpense != null
              ? 'Record this expense now →'
              : onTransferFunds != null
              ? 'Transfer funds →'
              : onMoveBudget != null
              ? 'Move budget →'
              : null,
          onActionTap: onRecordExpense ?? onTransferFunds ?? onMoveBudget,
        ),
      ],
    );
  }
}

// ============================================================================
// 4. TRANSFER MONEY BETWEEN ACCOUNTS (`04/Accounts.png` -> Transfer money)
// ============================================================================

Future<void> showTransferAccountsSheet(BuildContext context) async {
  HapticFeedback.lightImpact();
  final controller = BudgetController.instance;
  if (controller.accounts.length < 2) {
    showBudgetToast(
      context,
      'Add at least 2 accounts to transfer money between them.',
      isError: true,
    );
    return;
  }

  final amountCtrl = TextEditingController();
  String fromId = controller.accounts.first.id;
  String toId = controller.accounts[1].id;
  String? errorMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ModalControllerScope(
        controllers: [amountCtrl],
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    Text(
                      formatLedgerPeriod(controller.currency),
                      style: LedgerTypography.periodMeta(),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Transfer money',
                      style: LedgerTypography.serif(fontSize: 28),
                    ),
                    const SizedBox(height: 14),

                    const LedgerGuidanceBanner(
                      title: 'Your total stays the same.',
                      body:
                          'Transfer only between your own accounts. Your envelopes won’t change.',
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(18),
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
                          _fieldLabel('Amount (${controller.currency})'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) =>
                                setModalState(() => errorMsg = null),
                            decoration: _ledgerInputDecoration(
                              hint: '5,000.00',
                              prefixText: '${controller.currency} ',
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('From account'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: fromId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.accounts.map((acc) {
                                return DropdownMenuItem<String>(
                                  value: acc.id,
                                  child: Text(
                                    '${acc.name}  ·  ${formatCurrency(acc.balance, currency: controller.currency, includeCurrency: false)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    fromId = v;
                                    errorMsg = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('To account'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: toId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: controller.accounts.map((acc) {
                                return DropdownMenuItem<String>(
                                  value: acc.id,
                                  child: Text(
                                    '${acc.name}  ·  ${formatCurrency(acc.balance, currency: controller.currency, includeCurrency: false)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    toId = v;
                                    errorMsg = null;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text.trim());
                          if (fromId == toId) {
                            setModalState(
                              () => errorMsg =
                                  'Choose two different accounts.',
                            );
                            return;
                          }
                          if (amt == null || amt <= 0) {
                            setModalState(
                              () => errorMsg = 'Enter a valid transfer amount.',
                            );
                            return;
                          }
                          final ok = controller.transferBetweenAccounts(
                            fromAccountId: fromId,
                            toAccountId: toId,
                            amount: amt,
                          );
                          if (!ok) {
                            setModalState(
                              () => errorMsg =
                                  'Insufficient balance in source account.',
                            );
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          showBudgetToast(
                            context,
                            'Transferred ${formatCurrency(amt, currency: controller.currency)} between accounts.',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LedgerColors.primaryAction,
                          foregroundColor: LedgerColors.field,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Transfer money',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

// ============================================================================
// 5. MOVE BUDGET (UNALLOCATED <-> ENVELOPES OR ENVELOPE <-> ENVELOPE)
// ============================================================================

Future<void> showTransferEnvelopeSheet(
  BuildContext context, {
  String? initialFromId,
}) async {
  HapticFeedback.lightImpact();
  final controller = BudgetController.instance;
  final amountCtrl = TextEditingController();
  String fromId = initialFromId ??
      (controller.unallocatedPool > 0
          ? 'unallocated'
          : controller.envelopes.first.id);
  String toId = fromId == 'unallocated'
      ? controller.envelopes.first.id
      : (controller.envelopes.length > 1
          ? controller.envelopes[1].id
          : controller.envelopes.first.id);
  String? errorMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ModalControllerScope(
        controllers: [amountCtrl],
        child: StatefulBuilder(
          builder: (context, setModalState) {
            final bucketItems = <({String id, String name, double balance})>[
              (
                id: 'unallocated',
                name: 'Unallocated',
                balance: controller.unallocatedPool,
              ),
              for (final env in controller.envelopes)
                (id: env.id, name: env.name, balance: env.currentBalance),
            ];

            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    Text(
                      formatLedgerPeriod(controller.currency),
                      style: LedgerTypography.periodMeta(),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Move budget',
                      style: LedgerTypography.serif(fontSize: 28),
                    ),
                    const SizedBox(height: 14),

                    const LedgerGuidanceBanner(
                      title: 'Only the purpose changes.',
                      body:
                          'Choose Unallocated as the starting point to give available funds a purpose. Your accounts won’t change.',
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(18),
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
                          _fieldLabel('Amount (${controller.currency})'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) =>
                                setModalState(() => errorMsg = null),
                            decoration: _ledgerInputDecoration(
                              hint: '10,000.00',
                              prefixText: '${controller.currency} ',
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('From'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: fromId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: bucketItems.map((b) {
                                return DropdownMenuItem<String>(
                                  value: b.id,
                                  child: Text(
                                    '${b.name}  ·  ${formatCurrency(b.balance, currency: controller.currency, includeCurrency: false)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    fromId = v;
                                    errorMsg = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          _fieldLabel('To'),
                          const SizedBox(height: 6),
                          _dropdownBox(
                            child: DropdownButton<String>(
                              value: toId,
                              isExpanded: true,
                              dropdownColor: LedgerColors.field,
                              items: bucketItems.map((b) {
                                return DropdownMenuItem<String>(
                                  value: b.id,
                                  child: Text(
                                    '${b.name}  ·  ${formatCurrency(b.balance, currency: controller.currency, includeCurrency: false)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() {
                                    toId = v;
                                    errorMsg = null;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text.trim());
                          if (fromId == toId) {
                            setModalState(
                              () => errorMsg =
                                  'Source and destination must be different.',
                            );
                            return;
                          }
                          if (amt == null || amt <= 0) {
                            setModalState(
                              () => errorMsg = 'Enter a valid amount.',
                            );
                            return;
                          }
                          final ok = controller.moveBudget(
                            fromId: fromId,
                            toId: toId,
                            amount: amt,
                          );
                          if (!ok) {
                            setModalState(
                              () => errorMsg =
                                  'Insufficient balance in source bucket.',
                            );
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          showBudgetToast(
                            context,
                            'Moved ${formatCurrency(amt, currency: controller.currency)} cleanly.',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LedgerColors.primaryAction,
                          foregroundColor: LedgerColors.field,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Move budget',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

// ============================================================================
// 6. RECEIPT CAPTURE & OCR CONFIRMATION SHEET (§3.1.2)
// ============================================================================

Future<void> showScanReceiptSheet(BuildContext context) async {
  HapticFeedback.lightImpact();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => const _ReceiptCaptureSheetBody(),
  );
}

class _ReceiptCaptureSheetBody extends StatefulWidget {
  const _ReceiptCaptureSheetBody();

  @override
  State<_ReceiptCaptureSheetBody> createState() =>
      _ReceiptCaptureSheetBodyState();
}

class _ReceiptCaptureSheetBodyState extends State<_ReceiptCaptureSheetBody> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _vendorCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();

  bool _isScanning = false;
  ReceiptExtractionResult? _extracted;
  SampleReceiptPreset? _activeSample;
  String? _selectedEnvelopeId;
  late String _selectedAccountId;
  String? _errorMsg;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedAccountId = BudgetController.instance.primaryAccount.id;
  }

  @override
  void dispose() {
    _vendorCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null || !mounted) return;

      setState(() {
        _isScanning = true;
        _errorMsg = null;
        _activeSample = null;
      });

      final result = await ReceiptOcrService.extractFromImagePath(file.path);
      if (!mounted) return;

      setState(() {
        _isScanning = false;
        _extracted = result;
        _vendorCtrl.text = result.vendor;
        _amountCtrl.text =
            result.amount > 0 ? result.amount.toStringAsFixed(0) : '';
        _selectedEnvelopeId = result.suggestedEnvelopeId;
        _selectedDate = result.date;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _errorMsg =
            'Could not open ${source == ImageSource.camera ? "camera" : "gallery"}. Try selecting a sample receipt below.';
      });
    }
  }

  Future<void> _loadSample(SampleReceiptPreset preset) async {
    HapticFeedback.selectionClick();
    setState(() {
      _isScanning = true;
      _errorMsg = null;
      _activeSample = preset;
    });

    final result = await ReceiptOcrService.extractFromSample(preset);
    if (!mounted) return;

    setState(() {
      _isScanning = false;
      _extracted = result;
      _vendorCtrl.text = result.vendor;
      _amountCtrl.text = result.amount.toStringAsFixed(0);
      _selectedEnvelopeId = result.suggestedEnvelopeId;
      _selectedDate = result.date;
    });
  }

  void _confirmAndDeduct() {
    final controller = BudgetController.instance;
    final vendor = _vendorCtrl.text.trim();
    final amt = double.tryParse(_amountCtrl.text.trim());

    if (vendor.isEmpty) {
      setState(() => _errorMsg = 'Please enter or verify the vendor name.');
      return;
    }
    if (amt == null || amt <= 0) {
      setState(() => _errorMsg = 'Please enter the receipt total amount.');
      return;
    }

    final envId = _selectedEnvelopeId ?? 'env_personal';
    final env = controller.envelopeById(envId);

    controller.recordExpense(
      title: vendor,
      amount: amt,
      envelopeId: envId,
      accountId: _selectedAccountId,
      source: TransactionSource.ocrReceipt,
      receiptImagePath: _extracted?.imagePath,
      recipient: envId == 'env_family' ? 'Parents' : null,
      note: _extracted?.isSampleDemo == true
          ? 'Receipt OCR confirmation'
          : 'Captured from receipt photo',
      date: _selectedDate,
    );

    Navigator.of(context).pop();
    showBudgetToast(
      context,
      'Receipt saved: ${formatCurrency(amt, currency: controller.currency)} deducted from ${env.name}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = BudgetController.instance;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.only(
          left: 22,
          right: 22,
          top: 14,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sheetHandle(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Receipt Capture (OCR)',
                        style: LedgerTypography.serif(fontSize: 25),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _extracted == null
                            ? 'Capture or pick a receipt photo to extract & deduct'
                            : 'Verify extracted fields & confirm deduction',
                        style: const TextStyle(
                          fontSize: 12,
                          color: LedgerColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_extracted != null && !_isScanning)
                  TextButton(
                    onPressed: () => setState(() {
                      _extracted = null;
                      _activeSample = null;
                      _errorMsg = null;
                    }),
                    child: const Text(
                      'Retake',
                      style: TextStyle(
                        color: LedgerColors.primaryAction,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            if (_isScanning) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 34,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: LedgerColors.text,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.8,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(LedgerColors.reserve),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Analyzing Receipt...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Extracting vendor, amount, date & auto-suggesting envelope',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFAEC5BC),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_extracted == null) ...[
              Row(
                children: [
                  Expanded(
                    child: _CaptureOptionTile(
                      icon: Icons.camera_alt_rounded,
                      title: 'Take Photo',
                      subtitle: 'Open Camera',
                      primary: true,
                      onTap: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CaptureOptionTile(
                      icon: Icons.photo_library_rounded,
                      title: 'Gallery',
                      subtitle: 'Select Receipt',
                      primary: false,
                      onTap: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),

              if (_errorMsg != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMsg!,
                  style: const TextStyle(
                    color: LedgerColors.shortfall,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],

              const SizedBox(height: 18),
              const Text(
                'QUICK SAMPLE RECEIPTS (FOR DEMO)',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: LedgerColors.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ReceiptOcrService.samplePresets.map((preset) {
                  return ActionChip(
                    avatar: const Icon(
                      Icons.receipt_outlined,
                      size: 15,
                      color: LedgerColors.primaryAction,
                    ),
                    label: Text(
                      '${preset.label} • ${formatCurrency(preset.amount, currency: controller.currency)}',
                    ),
                    backgroundColor: LedgerColors.field,
                    labelStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: LedgerColors.text,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: LedgerColors.divider),
                    ),
                    onPressed: () => _loadSample(preset),
                  );
                }).toList(),
              ),
            ] else ...[
              if (_extracted!.imagePath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    height: 165,
                    color: LedgerColors.text,
                    child: Image.file(
                      File(_extracted!.imagePath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white54,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                )
              else if (_activeSample != null)
                Container(
                  width: double.infinity,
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
                          const Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: LedgerColors.primaryAction,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'OCR Extracted (${(_extracted!.confidence * 100).round()}% confidence)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: LedgerColors.primaryAction,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final line in _activeSample!.previewLines)
                        Text(
                          line,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            color: LedgerColors.secondaryText,
                            height: 1.4,
                          ),
                        ),
                    ],
                  ),
                ),

              const SizedBox(height: 14),
              _fieldLabel('Vendor / Merchant'),
              const SizedBox(height: 6),
              TextField(
                controller: _vendorCtrl,
                textCapitalization: TextCapitalization.words,
                onChanged: (val) {
                  final suggestion = ExpenseCategorizer.suggest(
                    val,
                    availableEnvelopes: controller.envelopes,
                  );
                  setState(() {
                    _errorMsg = null;
                    if (suggestion != null) {
                      _selectedEnvelopeId = suggestion.envelopeId;
                    }
                  });
                },
                decoration: _ledgerInputDecoration(
                  hint: 'Enter merchant name from receipt',
                ),
              ),
              const SizedBox(height: 12),

              _fieldLabel('Extracted Amount (${controller.currency})'),
              const SizedBox(height: 6),
              TextField(
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() => _errorMsg = null),
                decoration: _ledgerInputDecoration(
                  hint: 'Enter receipt total',
                  prefixText: '${controller.currency} ',
                ),
              ),
              const SizedBox(height: 12),

              _fieldLabel('Payment account'),
              const SizedBox(height: 6),
              _dropdownBox(
                child: DropdownButton<String>(
                  value: _selectedAccountId,
                  isExpanded: true,
                  dropdownColor: LedgerColors.field,
                  items: controller.accounts.map((acc) {
                    return DropdownMenuItem<String>(
                      value: acc.id,
                      child: Text(
                        acc.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: LedgerColors.text,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedAccountId = v);
                  },
                ),
              ),
              const SizedBox(height: 12),

              _fieldLabel('Suggested Envelope'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: controller.envelopes.map((env) {
                  final selected = env.id == _selectedEnvelopeId;
                  return ChoiceChip(
                    label: Text(env.name),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: LedgerColors.primaryAction,
                    backgroundColor: LedgerColors.field,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : LedgerColors.text,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: selected
                            ? LedgerColors.primaryAction
                            : LedgerColors.divider,
                      ),
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedEnvelopeId = env.id),
                  );
                }).toList(),
              ),

              if (_errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMsg!,
                  style: const TextStyle(
                    color: LedgerColors.shortfall,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _confirmAndDeduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LedgerColors.primaryAction,
                    foregroundColor: LedgerColors.field,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Confirm & Deduct from Envelope',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CaptureOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;

  const _CaptureOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? LedgerColors.primaryAction : LedgerColors.field,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: primary ? null : Border.all(color: LedgerColors.divider),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 26,
                color: primary ? Colors.white : LedgerColors.text,
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : LedgerColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: primary
                      ? const Color(0xFFCDE5DB)
                      : LedgerColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 7. TRANSACTION DETAIL & REVERSE SHEET
// ============================================================================

Future<void> showTransactionDetailSheet(
  BuildContext context,
  BudgetTransaction tx,
) async {
  HapticFeedback.selectionClick();
  final controller = BudgetController.instance;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final sign = tx.isNeutralMove
          ? ''
          : (tx.isIncome ? '+' : '-');
      final amountColor = tx.isNeutralMove
          ? LedgerColors.text
          : (tx.isIncome ? LedgerColors.incomeGreen : LedgerColors.text);

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetHandle(),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.title,
                          style: LedgerTypography.serif(fontSize: 22),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${tx.category} · ${tx.formattedTime}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: LedgerColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '$sign${formatCurrency(tx.amount, currency: controller.currency)}',
                    style: LedgerTypography.figure(
                      fontSize: 17,
                      color: amountColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MetaPill(
                    icon: tx.source == TransactionSource.ocrReceipt
                        ? Icons.document_scanner_rounded
                        : tx.source == TransactionSource.autoSplit
                        ? Icons.auto_awesome_rounded
                        : tx.source == TransactionSource.accountTransfer
                        ? Icons.swap_horiz_rounded
                        : Icons.edit_note_rounded,
                    label: tx.source == TransactionSource.ocrReceipt
                        ? 'OCR Receipt'
                        : tx.source == TransactionSource.autoSplit
                        ? 'Auto-Split Income'
                        : tx.source == TransactionSource.transfer
                        ? 'Budget Move'
                        : tx.source == TransactionSource.accountTransfer
                        ? 'Account Transfer'
                        : tx.source == TransactionSource.openingBalance
                        ? 'Opening Balance'
                        : 'Manual Entry',
                  ),
                  if (tx.accountId != null)
                    _MetaPill(
                      icon: Icons.account_balance_outlined,
                      label: controller.accountById(tx.accountId!).name,
                    ),
                  if (tx.recipient != null)
                    _MetaPill(
                      icon: Icons.favorite_rounded,
                      label: 'Recipient: ${tx.recipient}',
                    ),
                ],
              ),

              if (tx.note != null && tx.note!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: LedgerColors.field,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: LedgerColors.divider),
                  ),
                  child: Text(
                    tx.note!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: LedgerColors.secondaryText,
                    ),
                  ),
                ),
              ],

              if (tx.receiptImagePath != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(tx.receiptImagePath!),
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ],

              if (tx.allocationBreakdown != null &&
                  tx.allocationBreakdown!.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: LedgerColors.field,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: LedgerColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ALLOCATION BREAKDOWN',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: LedgerColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final entry in tx.allocationBreakdown!.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                controller.envelopeById(entry.key).name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: LedgerColors.text,
                                ),
                              ),
                              Text(
                                '+${formatCurrency(entry.value, currency: controller.currency)}',
                                style: LedgerTypography.figure(
                                  fontSize: 13,
                                  color: LedgerColors.incomeGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        controller.deleteTransaction(tx.id);
                        Navigator.of(sheetContext).pop();
                        showBudgetToast(
                          context,
                          'Entry deleted & balances restored.',
                        );
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: LedgerColors.shortfall,
                      ),
                      label: const Text(
                        'Delete & Reverse',
                        style: TextStyle(
                          color: LedgerColors.shortfall,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side:
                            const BorderSide(color: LedgerColors.cautionBorder),
                        backgroundColor: LedgerColors.cautionSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LedgerColors.primaryAction,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: LedgerColors.guidance,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: LedgerColors.primaryAction),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: LedgerColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 8. CONFIRM ASSIGN / AUTO-SPLIT UNALLOCATED POOL SHEET
// ============================================================================

Future<void> showConfirmSplitPoolSheet(BuildContext context) async {
  final controller = BudgetController.instance;
  final poolAmount = controller.unallocatedPool;
  if (poolAmount <= 0) {
    showBudgetToast(context, 'Unallocated pool is currently empty.');
    return;
  }

  HapticFeedback.lightImpact();
  final splitPreview = controller.previewIncomeSplit(poolAmount);
  final currency = controller.currency;
  final envs = controller.envelopes;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetHandle(),
              const SizedBox(height: 16),
              Text(
                'Confirm Income Split',
                style: LedgerTypography.serif(fontSize: 25),
              ),
              const SizedBox(height: 4),
              const Text(
                'Assign your unallocated funds across envelopes without moving cash between accounts.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: LedgerColors.secondaryText,
                ),
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: LedgerColors.text,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'UNALLOCATED TO ASSIGN',
                          style: TextStyle(
                            color: LedgerColors.reserve,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          '${envs.length} Envelopes',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatCurrency(poolAmount, currency: currency),
                      style: LedgerTypography.figure(
                        fontSize: 26,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: LedgerColors.field,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LedgerColors.divider),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < envs.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: envs[i].accentColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    envs[i].name,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: LedgerColors.text,
                                    ),
                                  ),
                                  Text(
                                    '${envs[i].allocationPercent.round()}% allocation rule',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: LedgerColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '+${formatCurrency(splitPreview[envs[i].id] ?? 0, currency: currency)}',
                              style: LedgerTypography.figure(
                                fontSize: 13.5,
                                color: LedgerColors.incomeGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < envs.length - 1)
                        const Divider(height: 1, color: LedgerColors.divider),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(sheetContext).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        backgroundColor: LedgerColors.field,
                        foregroundColor: LedgerColors.text,
                        side: const BorderSide(color: LedgerColors.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        controller.autoAllocateUnallocatedPool();
                        Navigator.of(sheetContext).pop();
                        showBudgetToast(
                          context,
                          '${formatCurrency(poolAmount, currency: currency)} split across all ${envs.length} envelopes.',
                        );
                      },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text(
                        'Confirm & Split',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LedgerColors.primaryAction,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ============================================================================
// 9. CREATE / EDIT CUSTOM ENVELOPE SHEET (`05/Envelopes.png` + Customization)
// ============================================================================

Future<void> showCreateOrEditEnvelopeSheet(
  BuildContext context, {
  BudgetEnvelope? existing,
}) async {
  HapticFeedback.lightImpact();
  final controller = BudgetController.instance;
  final isEditing = existing != null;

  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final noteCtrl = TextEditingController(text: existing?.categoryNote ?? '');
  final targetCtrl = TextEditingController(
    text: existing != null
        ? existing.targetAllocation.toStringAsFixed(0)
        : '30000',
  );
  final initialBalanceCtrl = TextEditingController(text: '0');

  String selectedIconKey = existing?.iconKey ?? 'car';
  Color selectedColor = existing?.accentColor ?? EnvelopeIcons.colorSwatches[0];
  double splitPercent = existing?.allocationPercent ?? 10.0;
  bool isProtected = existing?.isProtected ?? false;
  String? errorMsg;

  const templates = [
    (
      name: 'Transport',
      note: 'Fuel, commute & daily rides',
      icon: 'car',
      colorIdx: 0,
      target: '25000',
    ),
    (
      name: 'University Fees',
      note: 'Tuition, books & semester expenses',
      icon: 'school',
      colorIdx: 2,
      target: '40000',
    ),
    (
      name: 'Travel Fund',
      note: 'Trips, flights & vacations',
      icon: 'travel',
      colorIdx: 3,
      target: '50000',
    ),
    (
      name: 'Charity & Zakat',
      note: 'Giving & community support',
      icon: 'charity',
      colorIdx: 1,
      target: '20000',
    ),
  ];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.90,
    ),
    backgroundColor: LedgerColors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ModalControllerScope(
        controllers: [nameCtrl, noteCtrl, targetCtrl, initialBalanceCtrl],
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    Text(
                      isEditing ? 'Customize envelope' : 'Create an envelope',
                      style: LedgerTypography.serif(fontSize: 26),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEditing
                          ? 'Update name, color, icon or monthly target.'
                          : 'A new envelope starts at zero. Use Move budget to fund it.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: LedgerColors.secondaryText,
                      ),
                    ),

                    if (!isEditing) ...[
                      const SizedBox(height: 14),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: templates.map((tpl) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                avatar: Icon(
                                  EnvelopeIcons.fromKey(tpl.icon),
                                  size: 15,
                                  color:
                                      EnvelopeIcons.colorSwatches[tpl.colorIdx],
                                ),
                                label: Text(tpl.name),
                                backgroundColor: LedgerColors.field,
                                labelStyle: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: LedgerColors.text,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: const BorderSide(
                                    color: LedgerColors.divider,
                                  ),
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  setModalState(() {
                                    nameCtrl.text = tpl.name;
                                    noteCtrl.text = tpl.note;
                                    targetCtrl.text = tpl.target;
                                    selectedIconKey = tpl.icon;
                                    selectedColor = EnvelopeIcons
                                        .colorSwatches[tpl.colorIdx];
                                    errorMsg = null;
                                  });
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),

                    _fieldLabel('Envelope name'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setModalState(() => errorMsg = null),
                      decoration: _ledgerInputDecoration(
                        hint: 'e.g. Transport, University Tuition',
                      ),
                    ),
                    const SizedBox(height: 12),

                    _fieldLabel('Purpose / Description'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _ledgerInputDecoration(
                        hint: 'What is this envelope reserved for?',
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel(
                                'Monthly target (${controller.currency})',
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: targetCtrl,
                                keyboardType: TextInputType.number,
                                decoration: _ledgerInputDecoration(
                                  hint: '30000',
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isEditing) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _fieldLabel('Starting balance'),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: initialBalanceCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: _ledgerInputDecoration(hint: '0'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),

                    if (!isEditing) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Auto-split share of Salary',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: LedgerColors.text,
                            ),
                          ),
                          Text(
                            '${splitPercent.round()}%',
                            style: LedgerTypography.figure(
                              fontSize: 14,
                              color: LedgerColors.primaryAction,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: splitPercent,
                        min: 0,
                        max: 50,
                        divisions: 10,
                        activeColor: LedgerColors.primaryAction,
                        inactiveColor: LedgerColors.divider,
                        onChanged: (v) =>
                            setModalState(() => splitPercent = v),
                      ),
                    ],

                    const SizedBox(height: 10),
                    _fieldLabel('Color swatch'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: EnvelopeIcons.colorSwatches.map((color) {
                        final active =
                            color.toARGB32() == selectedColor.toARGB32();
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setModalState(() => selectedColor = color);
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: active
                                  ? Border.all(
                                      color: LedgerColors.text,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                            child: active
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    _fieldLabel('Icon'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: EnvelopeIcons.catalog.map((item) {
                        final active = item.key == selectedIconKey;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setModalState(() => selectedIconKey = item.key);
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: active
                                  ? LedgerColors.primaryAction
                                  : LedgerColors.field,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: active
                                    ? LedgerColors.primaryAction
                                    : LedgerColors.divider,
                              ),
                            ),
                            child: Icon(
                              item.icon,
                              size: 19,
                              color: active
                                  ? Colors.white
                                  : LedgerColors.secondaryText,
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    Row(
                      children: [
                        if (isEditing && existing.isCustom) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dlgCtx) => AlertDialog(
                                    backgroundColor: LedgerColors.field,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    title: Text('Delete "${existing.name}"?'),
                                    content: Text(
                                      existing.currentBalance > 0
                                          ? 'Remaining balance of ${formatCurrency(existing.currentBalance, currency: controller.currency)} returns safely to Unallocated funds.'
                                          : 'This envelope will be removed and split rules will rebalance to 100%.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(dlgCtx).pop(false),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            Navigator.of(dlgCtx).pop(true),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              LedgerColors.shortfall,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true && sheetContext.mounted) {
                                  controller.deleteCustomEnvelope(existing.id);
                                  Navigator.of(sheetContext).pop();
                                  if (context.mounted) {
                                    showBudgetToast(
                                      context,
                                      '"${existing.name}" removed.',
                                    );
                                  }
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                backgroundColor: LedgerColors.cautionSurface,
                                foregroundColor: LedgerColors.shortfall,
                                side: const BorderSide(
                                  color: LedgerColors.cautionBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Delete',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () {
                              final cleanName = nameCtrl.text.trim();
                              if (cleanName.length < 2) {
                                setModalState(
                                  () => errorMsg =
                                      'Please enter an envelope name (2+ characters).',
                                );
                                return;
                              }
                              final target =
                                  double.tryParse(targetCtrl.text.trim()) ??
                                      25000.0;
                              if (isEditing) {
                                controller.updateEnvelopeDetails(
                                  envelopeId: existing.id,
                                  name: cleanName,
                                  categoryNote: noteCtrl.text,
                                  targetAllocation: target,
                                  accentColor: selectedColor,
                                  iconKey: selectedIconKey,
                                  isProtected: isProtected,
                                );
                                Navigator.of(sheetContext).pop();
                                showBudgetToast(
                                  context,
                                  '"$cleanName" updated.',
                                );
                              } else {
                                final startBal = double.tryParse(
                                      initialBalanceCtrl.text.trim(),
                                    ) ??
                                    0.0;
                                controller.createCustomEnvelope(
                                  name: cleanName,
                                  categoryNote: noteCtrl.text,
                                  targetAllocation: target,
                                  allocationPercent: splitPercent,
                                  accentColor: selectedColor,
                                  iconKey: selectedIconKey,
                                  initialBalance: startBal,
                                  isProtected: isProtected,
                                );
                                Navigator.of(sheetContext).pop();
                                showBudgetToast(
                                  context,
                                  'Created "$cleanName" envelope.',
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: LedgerColors.primaryAction,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              isEditing ? 'Save changes' : 'Create envelope',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}
