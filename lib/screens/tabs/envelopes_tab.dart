import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/budget_models.dart';
import '../../services/budget_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/budget_action_sheets.dart';

/// Ledger Envelopes & Rules tab combining:
/// - Segment 0: Balances (`05/Envelopes.png` — Envelope balances + Move budget + Create an envelope)
/// - Segment 1: Rules (`06/Allocation rules.png` — Income sources + per-source rule editor + auto-split sliders)
/// - Segment 2: Family Support (Dedicated Protected Family Support Ledger §3.1.6)
class EnvelopesTab extends StatefulWidget {
  final int initialSegment; // 0 = Balances, 1 = Rules, 2 = Family Support

  const EnvelopesTab({super.key, this.initialSegment = 0});

  @override
  State<EnvelopesTab> createState() => _EnvelopesTabState();
}

class _EnvelopesTabState extends State<EnvelopesTab> {
  late int _segment;

  // Quick inline envelope creation (`05/Envelopes.png`)
  final TextEditingController _quickEnvNameCtrl = TextEditingController();

  // Allocation rules editor (`06/Allocation rules.png`)
  final TextEditingController _newSourceCtrl = TextEditingController();
  final TextEditingController _shareCtrl = TextEditingController(text: '20');
  String? _selectedRuleSourceId;
  String? _selectedRuleEnvelopeId;
  String? _ruleError;

  // Interactive sliders for Salary auto-split
  Map<String, double> _draftPercents = {};
  String _syncedSignature = '';
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 2);
    _syncState();
  }

  @override
  void dispose() {
    _quickEnvNameCtrl.dispose();
    _newSourceCtrl.dispose();
    _shareCtrl.dispose();
    super.dispose();
  }

  void _syncState() {
    final controller = BudgetController.instance;
    final envs = controller.envelopes;
    final sources = controller.incomeSources;

    if (sources.isNotEmpty &&
        (_selectedRuleSourceId == null ||
            !sources.any((s) => s.id == _selectedRuleSourceId))) {
      _selectedRuleSourceId = sources.first.id;
    }
    if (envs.isNotEmpty &&
        (_selectedRuleEnvelopeId == null ||
            !envs.any((e) => e.id == _selectedRuleEnvelopeId))) {
      _selectedRuleEnvelopeId = envs.first.id;
    }

    final signature =
        envs.map((e) => '${e.id}:${e.allocationPercent.round()}').join('|');
    if (signature != _syncedSignature && !_hasUnsavedChanges) {
      _draftPercents = {
        for (final env in envs) env.id: env.allocationPercent,
      };
      _syncedSignature = signature;
    } else {
      final currentIds = envs.map((e) => e.id).toSet();
      if (_draftPercents.length != currentIds.length ||
          !_draftPercents.keys.every(currentIds.contains)) {
        _draftPercents = {
          for (final env in envs) env.id: env.allocationPercent,
        };
        _syncedSignature = signature;
        _hasUnsavedChanges = false;
      }
    }
  }

  double get _draftTotal =>
      _draftPercents.values.fold<double>(0.0, (sum, v) => sum + v);

  bool get _isBalanced => (_draftTotal - 100.0).abs() < 0.01;

  void _updatePercent(String envId, double newVal) {
    final clamped = newVal.clamp(0.0, 90.0).roundToDouble();
    setState(() {
      _draftPercents[envId] = clamped;
      _hasUnsavedChanges = true;
    });
  }

  void _autoBalanceDraft() {
    HapticFeedback.selectionClick();
    final envs = BudgetController.instance.envelopes;
    final total = _draftTotal;
    if (total <= 0 && envs.isNotEmpty) {
      final even = (100.0 / envs.length).floorToDouble();
      double running = 0.0;
      final next = <String, double>{};
      for (int i = 0; i < envs.length; i++) {
        if (i == envs.length - 1) {
          next[envs[i].id] = 100.0 - running;
        } else {
          next[envs[i].id] = even;
          running += even;
        }
      }
      setState(() {
        _draftPercents = next;
        _hasUnsavedChanges = true;
      });
      return;
    }

    final diff = 100.0 - total;
    final currentPersonal = _draftPercents['env_personal'];
    if (currentPersonal != null &&
        currentPersonal + diff >= 0 &&
        currentPersonal + diff <= 90) {
      setState(() {
        _draftPercents['env_personal'] =
            (currentPersonal + diff).roundToDouble();
        _hasUnsavedChanges = true;
      });
      return;
    }

    final keys = _draftPercents.keys.toList();
    double running = 0.0;
    final next = <String, double>{};
    for (int i = 0; i < keys.length; i++) {
      final k = keys[i];
      if (i == keys.length - 1) {
        next[k] = (100.0 - running).clamp(0.0, 100.0);
      } else {
        final scaled = ((_draftPercents[k]! / total) * 100.0).roundToDouble();
        next[k] = scaled;
        running += scaled;
      }
    }
    setState(() {
      _draftPercents = next;
      _hasUnsavedChanges = true;
    });
  }

  void _saveSliderRules() {
    HapticFeedback.lightImpact();
    final ok = BudgetController.instance.updateAllocationRules(_draftPercents);
    if (ok) {
      setState(() {
        _hasUnsavedChanges = false;
        _syncedSignature = BudgetController.instance.envelopes
            .map((e) => '${e.id}:${e.allocationPercent.round()}')
            .join('|');
      });
      showBudgetToast(context, 'Allocation rules saved (100%).');
    } else {
      showBudgetToast(
        context,
        'Allocation rules must total 100%.',
        isError: true,
      );
    }
  }

  void _quickCreateEnvelope() {
    final name = _quickEnvNameCtrl.text.trim();
    if (name.length < 2) {
      showBudgetToast(
        context,
        'Enter an envelope name (2+ characters).',
        isError: true,
      );
      return;
    }
    HapticFeedback.lightImpact();
    BudgetController.instance.createCustomEnvelope(
      name: name,
      categoryNote: 'Reserved purpose envelope',
      targetAllocation: 25000,
      allocationPercent: 0,
      accentColor: EnvelopeIcons.colorSwatches[
          BudgetController.instance.envelopes.length %
              EnvelopeIcons.colorSwatches.length],
      iconKey: 'car',
      initialBalance: 0,
    );
    _quickEnvNameCtrl.clear();
    FocusScope.of(context).unfocus();
    showBudgetToast(context, 'Created "$name" envelope.');
  }

  void _handleAddSource() {
    final name = _newSourceCtrl.text.trim();
    if (name.length < 2) {
      showBudgetToast(context, 'Enter an income source name.', isError: true);
      return;
    }
    HapticFeedback.lightImpact();
    final created = BudgetController.instance.addIncomeSource(name);
    _newSourceCtrl.clear();
    setState(() => _selectedRuleSourceId = created.id);
    showBudgetToast(context, 'Added "$name" income source.');
  }

  void _handleSaveSourceShare() {
    if (_selectedRuleSourceId == null || _selectedRuleEnvelopeId == null) {
      return;
    }
    final pct = double.tryParse(_shareCtrl.text.trim());
    if (pct == null || pct < 0 || pct > 100) {
      setState(() => _ruleError = 'Enter a percentage between 0 and 100.');
      return;
    }

    final ok = BudgetController.instance.updateIncomeSourceShare(
      sourceId: _selectedRuleSourceId!,
      envelopeId: _selectedRuleEnvelopeId!,
      percent: pct,
    );
    if (!ok) {
      setState(
        () => _ruleError = 'The total per source can’t exceed 100%.',
      );
      return;
    }

    setState(() {
      _ruleError = null;
      _hasUnsavedChanges = false;
    });
    FocusScope.of(context).unfocus();
    showBudgetToast(context, 'Allocation rule saved.');
  }

  @override
  Widget build(BuildContext context) {
    final controller = BudgetController.instance;
    _syncState();
    final currency = controller.currency;
    final hidden = controller.hideBalances;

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
                _segment == 1
                    ? 'Rules'
                    : _segment == 2
                    ? 'Family Support'
                    : 'Envelopes',
                style: LedgerTypography.serif(fontSize: 32, height: 1.1),
              ),
            ),
            TextButton.icon(
              onPressed: () => showCreateOrEditEnvelopeSheet(context),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text(
                'New',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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
        Text(
          _segment == 1
              ? 'Choose how future payments from each source are divided. Past income stays as recorded.'
              : _segment == 2
              ? 'Dedicated ledger reserved for parents, household & family obligations.'
              : 'What the same money is reserved for.',
          style: const TextStyle(
            fontSize: 13.5,
            color: LedgerColors.secondaryText,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),

        // Clean 3-tab Ledger segment control
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: LedgerColors.guidance,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: _LedgerSegmentTab(
                  label: 'Balances',
                  selected: _segment == 0,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _segment = 0);
                  },
                ),
              ),
              Expanded(
                child: _LedgerSegmentTab(
                  label: 'Allocation Rules',
                  selected: _segment == 1,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _segment = 1);
                  },
                ),
              ),
              Expanded(
                child: _LedgerSegmentTab(
                  label: 'Family Support',
                  selected: _segment == 2,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _segment = 2);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (_segment == 0)
          ..._buildBalancesSegment(controller, currency, hidden)
        else if (_segment == 1)
          ..._buildRulesSegment(controller, currency, hidden)
        else
          ..._buildFamilySegment(controller, currency, hidden),
      ],
    );
  }

  List<Widget> _buildBalancesSegment(
    BudgetController controller,
    String currency,
    bool hidden,
  ) {
    final envs = controller.envelopes;

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              'Envelope balances',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LedgerTypography.serif(fontSize: 22),
            ),
          ),
          const SizedBox(width: 8),
          Text(currency, style: LedgerTypography.periodMeta()),
        ],
      ),
      const SizedBox(height: 10),
      const Divider(color: LedgerColors.divider),

      for (final env in envs) ...[
        InkWell(
          onTap: () => showCreateOrEditEnvelopeSheet(context, existing: env),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: env.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              env.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: LedgerColors.text,
                              ),
                            ),
                          ),
                          if (env.isProtected) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: LedgerColors.secondaryText,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${env.allocationPercent.round()}% rule · ${env.categoryNote}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: LedgerColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  formatCurrency(
                    env.currentBalance,
                    currency: currency,
                    hidden: hidden,
                    includeCurrency: false,
                    includeDecimals: true,
                  ),
                  style: LedgerTypography.figure(
                    fontSize: 15,
                    color: env.isOverdrawn
                        ? LedgerColors.shortfall
                        : LedgerColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(color: LedgerColors.divider),
      ],

      // Unallocated row
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Unallocated',
                style: TextStyle(
                  fontSize: 14,
                  color: LedgerColors.secondaryText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              formatCurrency(
                controller.unallocatedPool,
                currency: currency,
                hidden: hidden,
                includeCurrency: false,
                includeDecimals: true,
              ),
              style: LedgerTypography.figure(
                fontSize: 14.5,
                color: LedgerColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // Move budget + Split Unallocated actions (`Web/Envelopes.png`)
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: () => showTransferEnvelopeSheet(context),
            style: OutlinedButton.styleFrom(
              backgroundColor: LedgerColors.field,
              foregroundColor: LedgerColors.primaryAction,
              side: const BorderSide(color: LedgerColors.divider),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Move budget',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
          if (controller.unallocatedPool > 0)
            TextButton(
              onPressed: () => showConfirmSplitPoolSheet(context),
              style: TextButton.styleFrom(
                backgroundColor: LedgerColors.primaryAction,
                foregroundColor: LedgerColors.field,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Split unallocated',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      const SizedBox(height: 24),

      // Inline "Create an envelope" card (`05/Envelopes.png`)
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
              'Create an envelope',
              style: LedgerTypography.serif(fontSize: 23),
            ),
            const SizedBox(height: 14),
            const Text(
              'Envelope name',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LedgerColors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _quickEnvNameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Transport',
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
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'A new envelope starts at zero. Use Move budget to fund it.',
              style: TextStyle(
                fontSize: 12.5,
                color: LedgerColors.secondaryText,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _quickCreateEnvelope,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LedgerColors.primaryAction,
                    foregroundColor: LedgerColors.field,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Create envelope',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => showCreateOrEditEnvelopeSheet(context),
                  child: const Text(
                    'Advanced →',
                    style: TextStyle(
                      color: LedgerColors.primaryAction,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildRulesSegment(
    BudgetController controller,
    String currency,
    bool hidden,
  ) {
    final envs = controller.envelopes;
    final sources = controller.incomeSources;

    return [
      // 1. Income Sources list matching `06/Allocation rules.png`
      Text(
        'Income sources',
        style: LedgerTypography.serif(fontSize: 22),
      ),
      const SizedBox(height: 12),

      for (final src in sources) ...[
        Text(
          src.name,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: LedgerColors.text,
          ),
        ),
        const SizedBox(height: 6),
        const Divider(color: LedgerColors.divider),
        if (src.sharesByEnvelopeId.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'No split rules yet — income stays unallocated.',
              style: TextStyle(
                fontSize: 12.5,
                color: LedgerColors.secondaryText,
              ),
            ),
          )
        else
          for (final entry in src.sharesByEnvelopeId.entries)
            if (envs.any((e) => e.id == entry.key) && entry.value > 0) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.envelopeById(entry.key).name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: LedgerColors.text,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.value.round()}%',
                      style: LedgerTypography.figure(
                        fontSize: 14,
                        color: LedgerColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: LedgerColors.divider),
            ],
        if (src.unallocatedPercent > 0.1 &&
            src.sharesByEnvelopeId.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Unallocated remainder',
                    style: TextStyle(
                      fontSize: 13,
                      color: LedgerColors.secondaryText,
                    ),
                  ),
                ),
                Text(
                  '${src.unallocatedPercent.round()}%',
                  style: LedgerTypography.figure(
                    fontSize: 13,
                    color: LedgerColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: LedgerColors.divider),
        ],
        const SizedBox(height: 14),
      ],

      // Add new income source (`06/Allocation rules.png`)
      const Text(
        'New source name',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: LedgerColors.text,
        ),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _newSourceCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Consulting, Stipend...',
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
              ),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: _handleAddSource,
            style: ElevatedButton.styleFrom(
              backgroundColor: LedgerColors.primaryAction,
              foregroundColor: LedgerColors.field,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Add source',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      const SizedBox(height: 22),

      // 2. White "Allocation rule" Editor Card (`06/Allocation rules.png`)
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
              'Allocation rule',
              style: LedgerTypography.serif(fontSize: 23),
            ),
            const SizedBox(height: 14),
            const Text(
              'Income source',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LedgerColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: LedgerColors.field,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: LedgerColors.inputBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRuleSourceId,
                  isExpanded: true,
                  dropdownColor: LedgerColors.field,
                  items: sources.map((s) {
                    return DropdownMenuItem<String>(
                      value: s.id,
                      child: Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: LedgerColors.text,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _selectedRuleSourceId = v;
                        _ruleError = null;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              'Envelope',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LedgerColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: LedgerColors.field,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: LedgerColors.inputBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRuleEnvelopeId,
                  isExpanded: true,
                  dropdownColor: LedgerColors.field,
                  items: envs.map((e) {
                    return DropdownMenuItem<String>(
                      value: e.id,
                      child: Text(
                        e.name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: LedgerColors.text,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _selectedRuleEnvelopeId = v;
                        _ruleError = null;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              'Share (%)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LedgerColors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _shareCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _ruleError = null),
              decoration: InputDecoration(
                hintText: '30',
                filled: true,
                fillColor: LedgerColors.field,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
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
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This replaces the selected share. Enter 0 to remove it. The total per source can’t exceed 100%.',
              style: TextStyle(
                fontSize: 12,
                color: LedgerColors.secondaryText,
                height: 1.4,
              ),
            ),
            if (_ruleError != null) ...[
              const SizedBox(height: 8),
              Text(
                _ruleError!,
                style: const TextStyle(
                  color: LedgerColors.shortfall,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _handleSaveSourceShare,
              style: ElevatedButton.styleFrom(
                backgroundColor: LedgerColors.primaryAction,
                foregroundColor: LedgerColors.field,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Save rule',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),

      // 3. Interactive Auto-Split Rule Engine Sliders (preserves existing slider UX)
      Container(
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
                  'AUTO-SPLIT RULE ENGINE',
                  style: TextStyle(
                    color: LedgerColors.reserve,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _isBalanced
                        ? LedgerColors.primaryAction
                        : LedgerColors.shortfall,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _isBalanced
                        ? '100% Balanced'
                        : '${_draftTotal.round()}% (Need 100%)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    for (final env in envs)
                      if ((_draftPercents[env.id] ?? 0) > 0)
                        Expanded(
                          flex: (_draftPercents[env.id] ?? 1)
                              .round()
                              .clamp(1, 100),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            color: env.accentColor,
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      for (final env in envs) ...[
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LedgerColors.divider),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: env.accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      env.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: LedgerColors.text,
                      ),
                    ),
                  ),
                  Text(
                    '${(_draftPercents[env.id] ?? env.allocationPercent).round()}%',
                    style: LedgerTypography.figure(
                      fontSize: 14,
                      color: LedgerColors.primaryAction,
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 7),
                ),
                child: Slider(
                  value: (_draftPercents[env.id] ?? env.allocationPercent)
                      .clamp(0.0, 90.0),
                  min: 0,
                  max: 90,
                  divisions: 18,
                  activeColor: LedgerColors.primaryAction,
                  inactiveColor: LedgerColors.divider,
                  onChanged: (v) => _updatePercent(env.id, v),
                ),
              ),
            ],
          ),
        ),
      ],

      if (_hasUnsavedChanges || !_isBalanced) ...[
        Row(
          children: [
            if (!_isBalanced) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _autoBalanceDraft,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LedgerColors.text,
                    backgroundColor: LedgerColors.field,
                    side: const BorderSide(color: LedgerColors.divider),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Auto-Balance'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: ElevatedButton(
                onPressed: _isBalanced ? _saveSliderRules : null,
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
                  'Save Split Rules',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _buildFamilySegment(
    BudgetController controller,
    String currency,
    bool hidden,
  ) {
    final famEnv = controller.familySupportEnvelope;
    final ledger = controller.familySupportLedger;
    final allocatedMonth = controller.familySupportAllocatedThisMonth;
    final disbursedMonth = controller.familySupportDisbursedThisMonth;

    return [
      // Protected Family Support Hero Card in Deep Indigo-Teal gradient
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E3A8A), Color(0xFF0F766E)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      color: Color(0xFF99F6E4),
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'PROTECTED FAMILY LEDGER',
                      style: TextStyle(
                        color: Color(0xFF99F6E4),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${famEnv.allocationPercent.round()}% of Salary',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              formatCurrency(
                famEnv.currentBalance,
                currency: currency,
                hidden: hidden,
              ),
              style: LedgerTypography.figure(
                fontSize: 30,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Reserved strictly for parents, household & family obligations',
              style: TextStyle(
                color: Color(0xFFAEC5BC),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Allocated (Cycle)',
                          style: TextStyle(
                            color: Color(0xFFAEC5BC),
                            fontSize: 10.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatCurrency(
                            allocatedMonth,
                            currency: currency,
                            hidden: hidden,
                          ),
                          style: LedgerTypography.figure(
                            fontSize: 13.5,
                            color: LedgerColors.reserve,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sent to Family',
                          style: TextStyle(
                            color: Color(0xFFAEC5BC),
                            fontSize: 10.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatCurrency(
                            disbursedMonth,
                            currency: currency,
                            hidden: hidden,
                          ),
                          style: LedgerTypography.figure(
                            fontSize: 13.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => showAddExpenseSheet(
                  context,
                  initialEnvelopeId: 'env_family',
                  isFamilySupportMode: true,
                ),
                icon: const Icon(Icons.favorite_rounded, size: 17),
                label: const Text(
                  'Log Family Support Transfer',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LedgerColors.guidance,
                  foregroundColor: LedgerColors.text,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      Text(
        'Family Support Ledger',
        style: LedgerTypography.serif(fontSize: 21),
      ),
      const SizedBox(height: 8),
      const Divider(color: LedgerColors.divider),
      if (ledger.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Text(
            'No family support transactions yet.',
            style: TextStyle(color: LedgerColors.secondaryText, fontSize: 13),
          ),
        )
      else
        for (final tx in ledger) ...[
          Builder(
            builder: (context) {
              final isSplitAlloc = tx.isIncome &&
                  tx.allocationBreakdown?.containsKey('env_family') == true;
              final amt = isSplitAlloc
                  ? (tx.allocationBreakdown!['env_family'] ?? tx.amount)
                  : tx.amount;
              return InkWell(
                onTap: () => showTransactionDetailSheet(context, tx),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 52,
                        child: Text(
                          tx.shortLedgerDate,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: LedgerColors.secondaryText,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSplitAlloc
                                  ? 'Allocated from ${tx.title}'
                                  : tx.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: LedgerColors.text,
                              ),
                            ),
                            if (tx.recipient != null)
                              Text(
                                tx.recipient!,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: LedgerColors.secondaryText,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${tx.isIncome ? '+' : '-'}${formatCurrency(amt, currency: currency, hidden: hidden, includeCurrency: false)}',
                        style: LedgerTypography.figure(
                          fontSize: 14,
                          color: tx.isIncome
                              ? LedgerColors.incomeGreen
                              : LedgerColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const Divider(color: LedgerColors.divider),
        ],
    ];
  }
}

class _LedgerSegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LedgerSegmentTab({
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
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? LedgerColors.primaryAction : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? LedgerColors.field : LedgerColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
