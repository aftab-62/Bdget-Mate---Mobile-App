import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/budget_models.dart';
import '../theme/app_theme.dart';
import 'cashflow_forecast_engine.dart';

/// Central reactive state & persistence controller for Budget Mate (Ledger Edition).
///
/// Powers all views: Overview, Accounts, Envelopes & Rules, History,
/// Review & Cash-Flow Forecasts, and dual Account+Envelope Spending Check.
/// Persists every mutation locally via [SharedPreferences].
class BudgetController extends ChangeNotifier {
  BudgetController._() {
    _loadDefaultSeed();
  }

  static final BudgetController instance = BudgetController._();

  static const String _storageKey = 'budget_mate_state_v2';
  static const String _legacyStorageKey = 'budget_mate_state_v1';

  List<BudgetAccount> _accounts = [];
  List<BudgetEnvelope> _envelopes = [];
  List<IncomeSourceRule> _incomeSources = [];
  List<BudgetTransaction> _transactions = [];
  double _unallocatedPool = 0.0;
  String _currency = 'PKR';
  String _cycleStartDay = '1st of month';
  int _alertThresholdPercent = 80;
  bool _hideBalances = false;
  bool _initialized = false;

  List<BudgetAccount> get accounts => List.unmodifiable(_accounts);
  List<BudgetEnvelope> get envelopes => List.unmodifiable(_envelopes);
  List<IncomeSourceRule> get incomeSources => List.unmodifiable(_incomeSources);
  List<BudgetTransaction> get transactions => List.unmodifiable(_transactions);
  double get unallocatedPool => _unallocatedPool;
  String get currency => _currency;
  String get cycleStartDay => _cycleStartDay;
  int get alertThresholdPercent => _alertThresholdPercent;
  bool get hideBalances => _hideBalances;
  bool get isInitialized => _initialized;

  double get totalInEnvelopes =>
      _envelopes.fold(0.0, (sum, e) => sum + e.currentBalance);

  double get totalAcrossAccounts =>
      _accounts.fold(0.0, (sum, a) => sum + a.balance);

  double get totalTrackedFunds => totalInEnvelopes + _unallocatedPool;

  double get totalMonthlyTarget =>
      _envelopes.fold(0.0, (sum, e) => sum + e.targetAllocation);

  double get totalAllocationPercent =>
      _envelopes.fold(0.0, (sum, e) => sum + e.allocationPercent);

  BudgetAccount get primaryAccount => _accounts.first;

  BudgetAccount accountById(String id) => _accounts.firstWhere(
        (a) => a.id == id,
        orElse: () => _accounts.first,
      );

  BudgetEnvelope get familySupportEnvelope => _envelopes.firstWhere(
        (e) => e.id == 'env_family',
        orElse: () => _envelopes.first,
      );

  BudgetEnvelope envelopeById(String id) => _envelopes.firstWhere(
        (e) => e.id == id,
        orElse: () => _envelopes.first,
      );

  IncomeSourceRule sourceById(String id) => _incomeSources.firstWhere(
        (s) => s.id == id,
        orElse: () => _incomeSources.first,
      );

  /// Monthly Review — Earned income this month (excludes opening balances,
  /// account transfers, and envelope moves; matches `11/Monthly review.png`).
  double get earnedIncomeThisMonth {
    final now = DateTime.now();
    return _transactions
        .where(
          (tx) =>
              tx.isIncome &&
              !tx.isNeutralMove &&
              tx.timestamp.year == now.year &&
              tx.timestamp.month == now.month,
        )
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Monthly Review — Recorded expenses this month (excludes transfers & moves).
  double get recordedExpensesThisMonth {
    final now = DateTime.now();
    return _transactions
        .where(
          (tx) =>
              !tx.isIncome &&
              !tx.isNeutralMove &&
              tx.timestamp.year == now.year &&
              tx.timestamp.month == now.month,
        )
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Net cash flow this month (`earnedIncomeThisMonth - recordedExpensesThisMonth`).
  double get netChangeThisMonth =>
      earnedIncomeThisMonth - recordedExpensesThisMonth;

  /// All transactions touching the dedicated Family Support ledger (§3.1.6):
  /// direct Family Support expenses, transfers, AND income split allocations.
  List<BudgetTransaction> get familySupportLedger {
    return _transactions.where((tx) {
      if (tx.envelopeId == 'env_family') return true;
      if (tx.allocationBreakdown != null &&
          (tx.allocationBreakdown!['env_family'] ?? 0) > 0) {
        return true;
      }
      return false;
    }).toList();
  }

  double get familySupportDisbursedThisMonth {
    final now = DateTime.now();
    return _transactions
        .where(
          (tx) =>
              !tx.isIncome &&
              !tx.isNeutralMove &&
              tx.envelopeId == 'env_family' &&
              tx.timestamp.year == now.year &&
              tx.timestamp.month == now.month,
        )
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double get familySupportAllocatedThisMonth {
    final now = DateTime.now();
    double total = 0.0;
    for (final tx in _transactions) {
      if (tx.timestamp.year != now.year || tx.timestamp.month != now.month) {
        continue;
      }
      if (tx.isIncome && tx.envelopeId == 'env_family') {
        total += tx.amount;
      } else if (tx.isIncome && tx.allocationBreakdown != null) {
        total += tx.allocationBreakdown!['env_family'] ?? 0.0;
      }
    }
    return total;
  }

  /// Live dynamic 7 or 14-day forecast computed from real transactions (§3.1.4).
  CashFlowForecastSummary computeForecast({int horizonDays = 7}) {
    return CashFlowForecastEngine.generate(
      envelopes: _envelopes,
      transactions: _transactions,
      horizonDays: horizonDays,
    );
  }

  /// Loads persisted data from SharedPreferences (safe to call multiple times).
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw =
          prefs.getString(_storageKey) ?? prefs.getString(_legacyStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final rawAccounts = map['accounts'] as List<dynamic>?;
        final rawEnvs = map['envelopes'] as List<dynamic>?;
        final rawSources = map['incomeSources'] as List<dynamic>?;
        final rawTxs = map['transactions'] as List<dynamic>?;

        if (rawEnvs != null && rawEnvs.isNotEmpty) {
          _envelopes = rawEnvs
              .map((e) => BudgetEnvelope.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        if (rawTxs != null) {
          _transactions = rawTxs
              .map(
                (t) => BudgetTransaction.fromJson(t as Map<String, dynamic>),
              )
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        }
        _unallocatedPool = (map['unallocatedPool'] as num?)?.toDouble() ?? 0.0;
        if (rawAccounts != null && rawAccounts.isNotEmpty) {
          _accounts = rawAccounts
              .map((a) => BudgetAccount.fromJson(a as Map<String, dynamic>))
              .toList();
        } else {
          // Hydrate default accounts synced with legacy v1 total balance
          _accounts = [
            BudgetAccount(
              id: 'acc_bank',
              name: 'Bank account',
              balance: totalInEnvelopes,
              openingBalance: totalInEnvelopes,
              createdAt: DateTime.now(),
            ),
            BudgetAccount(
              id: 'acc_wallet',
              name: 'Wallet',
              balance: _unallocatedPool,
              openingBalance: _unallocatedPool,
              createdAt: DateTime.now(),
            ),
          ];
        }
        if (rawSources != null && rawSources.isNotEmpty) {
          _incomeSources = rawSources
              .map(
                (s) => IncomeSourceRule.fromJson(s as Map<String, dynamic>),
              )
              .toList();
        } else {
          _syncDefaultIncomeSources();
        }
        _currency = map['currency'] as String? ?? 'PKR';
        _cycleStartDay = map['cycleStartDay'] as String? ?? '1st of month';
        _alertThresholdPercent =
            (map['alertThresholdPercent'] as num?)?.toInt() ?? 80;
        _hideBalances = map['hideBalances'] as bool? ?? false;
      }
    } catch (_) {
      // Keep clean defaults if storage is unavailable (e.g. unit tests)
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'accounts': _accounts.map((a) => a.toJson()).toList(),
        'envelopes': _envelopes.map((e) => e.toJson()).toList(),
        'incomeSources': _incomeSources.map((s) => s.toJson()).toList(),
        'transactions': _transactions.map((t) => t.toJson()).toList(),
        'unallocatedPool': _unallocatedPool,
        'currency': _currency,
        'cycleStartDay': _cycleStartDay,
        'alertThresholdPercent': _alertThresholdPercent,
        'hideBalances': _hideBalances,
      });
      await prefs.setString(_storageKey, payload);
    } catch (_) {
      // Graceful fallback in non-plugin test bindings
    }
  }

  void _syncDefaultIncomeSources() {
    _incomeSources = [
      IncomeSourceRule(
        id: 'src_salary',
        name: 'Salary',
        sharesByEnvelopeId: {
          for (final env in _envelopes) env.id: env.allocationPercent,
        },
      ),
      const IncomeSourceRule(
        id: 'src_freelance',
        name: 'Freelance',
        sharesByEnvelopeId: {
          'env_personal': 30.0,
          'env_family': 20.0,
          'env_savings': 35.0,
          'env_emergency': 15.0,
        },
      ),
    ];
  }

  void _loadDefaultSeed() {
    final now = DateTime.now();

    _envelopes = [
      const BudgetEnvelope(
        id: 'env_personal',
        name: 'Personal Needs',
        currentBalance: 62500.0,
        targetAllocation: 105000.0,
        allocationPercent: 35.0,
        accentColor: LedgerColors.primaryAction,
        iconKey: 'person',
        categoryNote: 'Groceries, bills, transport & daily living',
      ),
      const BudgetEnvelope(
        id: 'env_family',
        name: 'Family Support',
        currentBalance: 45000.0,
        targetAllocation: 60000.0,
        allocationPercent: 20.0,
        accentColor: LedgerColors.family,
        iconKey: 'family',
        categoryNote: 'Protected parents remittance & household obligations',
        isProtected: true,
      ),
      const BudgetEnvelope(
        id: 'env_savings',
        name: 'Savings',
        currentBalance: 165000.0,
        targetAllocation: 90000.0,
        allocationPercent: 30.0,
        accentColor: LedgerColors.savings,
        iconKey: 'savings',
        categoryNote: 'Long-term goals & halal investments',
      ),
      const BudgetEnvelope(
        id: 'env_emergency',
        name: 'Emergency Fund',
        currentBalance: 95000.0,
        targetAllocation: 45000.0,
        allocationPercent: 15.0,
        accentColor: LedgerColors.reserve,
        iconKey: 'shield',
        categoryNote: 'Protected 3-month reserve buffer',
        isProtected: true,
      ),
    ];

    _unallocatedPool = 15000.0;

    // Accounts mirror the exact tracked funds (367,500 in envelopes + 15,000 unallocated = 382,500)
    _accounts = [
      BudgetAccount(
        id: 'acc_bank',
        name: 'Bank account',
        balance: 367500.0,
        openingBalance: 125000.0,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      BudgetAccount(
        id: 'acc_wallet',
        name: 'Wallet',
        balance: 15000.0,
        openingBalance: 15000.0,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
    ];

    _syncDefaultIncomeSources();

    _transactions = [
      BudgetTransaction(
        id: 'tx_seed_1',
        title: 'Monthly Salary Deposit',
        envelopeId: 'auto_split',
        category: 'Bank account',
        amount: 300000.0,
        isIncome: true,
        timestamp: now.subtract(const Duration(days: 6, hours: 3)),
        source: TransactionSource.autoSplit,
        accountId: 'acc_bank',
        allocationBreakdown: const {
          'env_personal': 105000.0,
          'env_family': 60000.0,
          'env_savings': 90000.0,
          'env_emergency': 45000.0,
        },
      ),
      BudgetTransaction(
        id: 'tx_seed_2',
        title: 'Parents Monthly Remittance',
        envelopeId: 'env_family',
        category: 'Family Support',
        amount: 15000.0,
        isIncome: false,
        timestamp: now.subtract(const Duration(days: 4, hours: 2)),
        source: TransactionSource.manual,
        accountId: 'acc_bank',
        recipient: 'Parents',
        note: 'Monthly home allowance',
      ),
      BudgetTransaction(
        id: 'tx_seed_3',
        title: 'LESCO Electricity Bill',
        envelopeId: 'env_personal',
        category: 'Personal Needs',
        amount: 18500.0,
        isIncome: false,
        timestamp: now.subtract(const Duration(days: 3, hours: 5)),
        source: TransactionSource.manual,
        accountId: 'acc_bank',
      ),
      BudgetTransaction(
        id: 'tx_seed_4',
        title: 'Metro Cash & Carry',
        envelopeId: 'env_personal',
        category: 'Personal Needs',
        amount: 14200.0,
        isIncome: false,
        timestamp: now.subtract(const Duration(days: 1, hours: 6)),
        source: TransactionSource.ocrReceipt,
        accountId: 'acc_bank',
        note: 'Weekly groceries receipt',
      ),
      BudgetTransaction(
        id: 'tx_seed_5',
        title: 'PSO Fuel & Commute',
        envelopeId: 'env_personal',
        category: 'Personal Needs',
        amount: 9800.0,
        isIncome: false,
        timestamp: now.subtract(const Duration(hours: 5)),
        source: TransactionSource.manual,
        accountId: 'acc_bank',
      ),
      BudgetTransaction(
        id: 'tx_seed_6',
        title: 'Opening balance',
        envelopeId: 'unallocated',
        category: 'Wallet',
        amount: 15000.0,
        isIncome: true,
        timestamp: now.subtract(const Duration(days: 9)),
        source: TransactionSource.openingBalance,
        accountId: 'acc_wallet',
      ),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  // ==========================================================================
  // ACCOUNTS & TRANSFERS (`04/Accounts.png`)
  // ==========================================================================

  /// Adds a new cash/bank account. Opening money goes to Unallocated funds
  /// and stays out of earned income (exact Ledger accounting rule).
  BudgetAccount addAccount({
    required String name,
    double openingBalance = 0.0,
  }) {
    final cleanName = name.trim().isEmpty ? 'Account' : name.trim();
    final safeOpening = openingBalance.clamp(0.0, double.infinity);

    final newAcc = BudgetAccount(
      id: 'acc_${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      balance: safeOpening,
      openingBalance: safeOpening,
      createdAt: DateTime.now(),
    );

    _accounts = [..._accounts, newAcc];

    if (safeOpening > 0) {
      _unallocatedPool += safeOpening;
      _transactions.insert(
        0,
        BudgetTransaction(
          id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
          title: 'Opening balance',
          envelopeId: 'unallocated',
          category: cleanName,
          amount: safeOpening,
          isIncome: true,
          timestamp: DateTime.now(),
          source: TransactionSource.openingBalance,
          accountId: newAcc.id,
          note: 'Opening money stays out of earned income',
        ),
      );
    }

    notifyListeners();
    _persist();
    return newAcc;
  }

  /// Transfers money between two accounts without altering envelopes or
  /// monthly earned income/expenses (`04/Accounts.png` -> Transfer money).
  bool transferBetweenAccounts({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String? note,
  }) {
    if (fromAccountId == toAccountId || amount <= 0) return false;
    final fromAcc = accountById(fromAccountId);
    final toAcc = accountById(toAccountId);
    if (fromAcc.balance < amount) return false;

    _accounts = _accounts.map((acc) {
      if (acc.id == fromAcc.id) {
        return acc.copyWith(balance: acc.balance - amount);
      }
      if (acc.id == toAcc.id) {
        return acc.copyWith(balance: acc.balance + amount);
      }
      return acc;
    }).toList();

    _transactions.insert(
      0,
      BudgetTransaction(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        title: 'Account transfer',
        envelopeId: 'account_transfer',
        category: '${fromAcc.name} → ${toAcc.name}',
        amount: amount,
        isIncome: false,
        timestamp: DateTime.now(),
        source: TransactionSource.accountTransfer,
        accountId: fromAcc.id,
        toAccountId: toAcc.id,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
      ),
    );

    notifyListeners();
    _persist();
    return true;
  }

  // ==========================================================================
  // INCOME SOURCES & ALLOCATION RULES (`06/Allocation rules.png`)
  // ==========================================================================

  /// Adds a new named income source (e.g., Freelance, Consulting, Stipend).
  IncomeSourceRule addIncomeSource(String name) {
    final cleanName = name.trim().isEmpty ? 'Other income' : name.trim();
    final created = IncomeSourceRule(
      id: 'src_${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      sharesByEnvelopeId: const {},
    );
    _incomeSources = [..._incomeSources, created];
    notifyListeners();
    _persist();
    return created;
  }

  /// Replaces a single envelope share (%) for an income source (`06/Allocation rules.png`).
  /// Enter 0 to remove it. Total per source cannot exceed 100%.
  bool updateIncomeSourceShare({
    required String sourceId,
    required String envelopeId,
    required double percent,
  }) {
    final idx = _incomeSources.indexWhere((s) => s.id == sourceId);
    if (idx == -1 || percent < 0 || percent > 100) return false;

    final current = _incomeSources[idx];
    final nextShares = Map<String, double>.from(current.sharesByEnvelopeId);
    if (percent == 0) {
      nextShares.remove(envelopeId);
    } else {
      nextShares[envelopeId] = percent;
    }

    final total = nextShares.values.fold<double>(0.0, (s, v) => s + v);
    if (total > 100.01) return false;

    final updated = current.copyWith(sharesByEnvelopeId: nextShares);
    _incomeSources = [
      for (int i = 0; i < _incomeSources.length; i++)
        i == idx ? updated : _incomeSources[i],
    ];

    // Keep Salary source synced with core envelope allocation percentages
    if (sourceId == 'src_salary') {
      _envelopes = _envelopes
          .map(
            (env) => env.copyWith(
              allocationPercent: nextShares[env.id] ?? 0.0,
            ),
          )
          .toList();
    }

    notifyListeners();
    _persist();
    return true;
  }

  /// Calculates the exact PKR split across envelopes for [amount] using either
  /// the selected [incomeSourceId] rules or default envelope percentages.
  Map<String, double> previewIncomeSplit(
    double amount, {
    String? incomeSourceId,
  }) {
    final result = <String, double>{};
    if (amount <= 0 || _envelopes.isEmpty) return result;

    if (incomeSourceId != null) {
      final src = sourceById(incomeSourceId);
      final shares = src.sharesByEnvelopeId;
      double allocated = 0.0;
      final activeEntries = shares.entries
          .where((e) => e.value > 0 && _envelopes.any((env) => env.id == e.key))
          .toList();
      final totalShare =
          activeEntries.fold<double>(0.0, (s, e) => s + e.value);

      for (int i = 0; i < activeEntries.length; i++) {
        final entry = activeEntries[i];
        if (i == activeEntries.length - 1 && (totalShare - 100.0).abs() < 0.01) {
          result[entry.key] =
              double.parse((amount - allocated).toStringAsFixed(2));
        } else {
          final shareAmt =
              double.parse((amount * (entry.value / 100.0)).toStringAsFixed(2));
          result[entry.key] = shareAmt;
          allocated += shareAmt;
        }
      }
      return result;
    }

    final totalPct = totalAllocationPercent;
    if (totalPct <= 0) return result;

    double allocatedSoFar = 0.0;
    for (int i = 0; i < _envelopes.length; i++) {
      final env = _envelopes[i];
      if (i == _envelopes.length - 1 && (totalPct - 100.0).abs() < 0.01) {
        result[env.id] = double.parse(
          (amount - allocatedSoFar).toStringAsFixed(2),
        );
      } else {
        final share = double.parse(
          (amount * (env.allocationPercent / 100.0)).toStringAsFixed(2),
        );
        result[env.id] = share;
        allocatedSoFar += share;
      }
    }
    return result;
  }

  /// Records income into [accountId] (defaults to primary account) and either
  /// automatically splits it across envelopes by rule or puts it in Unallocated.
  Map<String, double> recordIncome({
    required double amount,
    required String sourceTitle,
    bool autoSplit = true,
    String? accountId,
    String? incomeSourceId,
    String? note,
  }) {
    if (amount <= 0) return {};

    final cleanTitle =
        sourceTitle.trim().isEmpty ? 'Income Deposit' : sourceTitle.trim();
    final targetAccount =
        accountId != null ? accountById(accountId) : primaryAccount;

    // Credit physical account balance
    _accounts = _accounts.map((acc) {
      if (acc.id != targetAccount.id) return acc;
      return acc.copyWith(balance: acc.balance + amount);
    }).toList();

    if (autoSplit) {
      final split = previewIncomeSplit(
        amount,
        incomeSourceId: incomeSourceId,
      );
      final allocatedTotal =
          split.values.fold<double>(0.0, (sum, v) => sum + v);
      final remainder = (amount - allocatedTotal).clamp(0.0, amount);

      _envelopes = _envelopes.map((env) {
        final delta = split[env.id] ?? 0.0;
        return env.copyWith(currentBalance: env.currentBalance + delta);
      }).toList();
      _unallocatedPool += remainder;

      _transactions.insert(
        0,
        BudgetTransaction(
          id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
          title: cleanTitle,
          envelopeId: 'auto_split',
          category: targetAccount.name,
          amount: amount,
          isIncome: true,
          timestamp: DateTime.now(),
          source: TransactionSource.autoSplit,
          accountId: targetAccount.id,
          note: note?.trim().isEmpty == true ? null : note?.trim(),
          allocationBreakdown: split,
        ),
      );

      notifyListeners();
      _persist();
      return split;
    } else {
      _unallocatedPool += amount;
      _transactions.insert(
        0,
        BudgetTransaction(
          id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
          title: cleanTitle,
          envelopeId: 'unallocated',
          category: targetAccount.name,
          amount: amount,
          isIncome: true,
          timestamp: DateTime.now(),
          source: TransactionSource.manual,
          accountId: targetAccount.id,
          note: note?.trim().isEmpty == true ? null : note?.trim(),
        ),
      );
      notifyListeners();
      _persist();
      return {};
    }
  }

  /// Distributes the entire unallocated pool across envelopes using current rules
  /// WITHOUT altering account balances or earned income (pure budget assignment).
  Map<String, double> autoAllocateUnallocatedPool() {
    if (_unallocatedPool <= 0) return {};
    final pool = _unallocatedPool;
    final split = previewIncomeSplit(pool);
    if (split.isEmpty) return {};

    final allocated = split.values.fold<double>(0.0, (s, v) => s + v);
    _unallocatedPool = (pool - allocated).clamp(0.0, double.infinity);

    _envelopes = _envelopes.map((env) {
      final delta = split[env.id] ?? 0.0;
      return env.copyWith(currentBalance: env.currentBalance + delta);
    }).toList();

    _transactions.insert(
      0,
      BudgetTransaction(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        title: 'Assigned unallocated funds',
        envelopeId: 'auto_split',
        category: 'Budget move',
        amount: allocated,
        isIncome: true,
        timestamp: DateTime.now(),
        source: TransactionSource.transfer,
        allocationBreakdown: split,
      ),
    );

    notifyListeners();
    _persist();
    return split;
  }

  /// Records an expense (manual or OCR receipt) and deducts it live from BOTH
  /// the target envelope AND the selected payment account.
  BudgetTransaction recordExpense({
    required String title,
    required double amount,
    required String envelopeId,
    String? accountId,
    TransactionSource source = TransactionSource.manual,
    String? receiptImagePath,
    String? recipient,
    String? note,
    DateTime? date,
  }) {
    final targetEnv = envelopeById(envelopeId);
    final targetAcc =
        accountId != null ? accountById(accountId) : primaryAccount;

    _envelopes = _envelopes.map((env) {
      if (env.id != targetEnv.id) return env;
      return env.copyWith(currentBalance: env.currentBalance - amount);
    }).toList();

    _accounts = _accounts.map((acc) {
      if (acc.id != targetAcc.id) return acc;
      return acc.copyWith(balance: acc.balance - amount);
    }).toList();

    final tx = BudgetTransaction(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'Expense' : title.trim(),
      envelopeId: targetEnv.id,
      category: targetEnv.name,
      amount: amount,
      isIncome: false,
      timestamp: date ?? DateTime.now(),
      source: source,
      accountId: targetAcc.id,
      receiptImagePath: receiptImagePath,
      recipient: recipient?.trim().isEmpty == true ? null : recipient?.trim(),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );

    _transactions.insert(0, tx);
    _transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();
    _persist();
    return tx;
  }

  /// Updates percentage allocation rules (must sum to 100%) and refreshes
  /// monthly target allocations & Salary income source proportionally (§3.1.1).
  bool updateAllocationRules(Map<String, double> percentagesById) {
    final total = percentagesById.values.fold<double>(0.0, (s, v) => s + v);
    if ((total - 100.0).abs() > 0.5) return false;

    final baseMonthlyBudget =
        totalMonthlyTarget > 0 ? totalMonthlyTarget : 300000.0;

    _envelopes = _envelopes.map((env) {
      final newPct = percentagesById[env.id] ?? env.allocationPercent;
      return env.copyWith(
        allocationPercent: newPct,
        targetAllocation:
            (baseMonthlyBudget * (newPct / 100.0)).roundToDouble(),
      );
    }).toList();

    // Keep Salary source rule in sync
    _incomeSources = _incomeSources.map((src) {
      if (src.id != 'src_salary') return src;
      return src.copyWith(
        sharesByEnvelopeId: {
          for (final env in _envelopes) env.id: env.allocationPercent,
        },
      );
    }).toList();

    notifyListeners();
    _persist();
    return true;
  }

  /// Creates a new custom user-defined envelope and smoothly rebalances
  /// existing split rules so total allocation stays exactly 100% (§3.1.1).
  BudgetEnvelope createCustomEnvelope({
    required String name,
    required String categoryNote,
    required double targetAllocation,
    required double allocationPercent,
    required Color accentColor,
    required String iconKey,
    double initialBalance = 0.0,
    bool isProtected = false,
  }) {
    final cleanName = name.trim();
    final safePct = allocationPercent.clamp(0.0, 60.0).roundToDouble();

    if (safePct > 0 && _envelopes.isNotEmpty) {
      final remainingTarget = 100.0 - safePct;
      final currentSum = totalAllocationPercent;
      double allocated = 0.0;

      final rebalanced = <BudgetEnvelope>[];
      for (int i = 0; i < _envelopes.length; i++) {
        final env = _envelopes[i];
        final double newPct;
        if (i == _envelopes.length - 1) {
          newPct = (remainingTarget - allocated).clamp(0.0, 100.0);
        } else if (currentSum > 0) {
          newPct = ((env.allocationPercent / currentSum) * remainingTarget)
              .roundToDouble()
              .clamp(0.0, remainingTarget - allocated);
          allocated += newPct;
        } else {
          newPct = 0.0;
        }
        rebalanced.add(env.copyWith(allocationPercent: newPct));
      }
      _envelopes = rebalanced;
    }

    final newEnv = BudgetEnvelope(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      currentBalance: initialBalance.clamp(0.0, double.infinity),
      targetAllocation: targetAllocation > 0 ? targetAllocation : 25000.0,
      allocationPercent: safePct,
      accentColor: accentColor,
      iconKey: iconKey,
      categoryNote: categoryNote.trim().isEmpty
          ? 'Custom purpose envelope'
          : categoryNote.trim(),
      isProtected: isProtected,
      isCustom: true,
    );

    _envelopes = [..._envelopes, newEnv];

    // Sync Salary source shares
    _incomeSources = _incomeSources.map((src) {
      if (src.id != 'src_salary') return src;
      return src.copyWith(
        sharesByEnvelopeId: {
          for (final env in _envelopes) env.id: env.allocationPercent,
        },
      );
    }).toList();

    if (initialBalance > 0) {
      // Credit primary account so accounting stays balanced
      final acc = primaryAccount;
      _accounts = _accounts.map((a) {
        if (a.id != acc.id) return a;
        return a.copyWith(balance: a.balance + initialBalance);
      }).toList();

      _transactions.insert(
        0,
        BudgetTransaction(
          id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
          title: 'Initial Deposit: $cleanName',
          envelopeId: newEnv.id,
          category: cleanName,
          amount: initialBalance,
          isIncome: true,
          timestamp: DateTime.now(),
          source: TransactionSource.openingBalance,
          accountId: acc.id,
          note: 'Starting balance for custom envelope',
        ),
      );
    }

    notifyListeners();
    _persist();
    return newEnv;
  }

  /// Edits an existing envelope's metadata.
  void updateEnvelopeDetails({
    required String envelopeId,
    required String name,
    required String categoryNote,
    required double targetAllocation,
    required Color accentColor,
    required String iconKey,
    required bool isProtected,
  }) {
    _envelopes = _envelopes.map((env) {
      if (env.id != envelopeId) return env;
      return env.copyWith(
        name: name.trim().isEmpty ? env.name : name.trim(),
        categoryNote: categoryNote.trim().isEmpty
            ? env.categoryNote
            : categoryNote.trim(),
        targetAllocation:
            targetAllocation > 0 ? targetAllocation : env.targetAllocation,
        accentColor: accentColor,
        iconKey: iconKey,
        isProtected: isProtected,
      );
    }).toList();

    notifyListeners();
    _persist();
  }

  /// Safely deletes a custom envelope, returning any remaining positive
  /// balance to the Unallocated Pool and redistributing its split % to 100%.
  bool deleteCustomEnvelope(String envelopeId) {
    final idx = _envelopes.indexWhere((e) => e.id == envelopeId);
    if (idx == -1) return false;
    final target = _envelopes[idx];
    if (!target.isCustom) return false;

    if (target.currentBalance > 0) {
      _unallocatedPool += target.currentBalance;
    }

    final remaining = List<BudgetEnvelope>.from(_envelopes)..removeAt(idx);
    final freedPct = target.allocationPercent;

    if (freedPct > 0 && remaining.isNotEmpty) {
      final personalIdx = remaining.indexWhere((e) => e.id == 'env_personal');
      final receiverIdx = personalIdx != -1 ? personalIdx : 0;
      final receiver = remaining[receiverIdx];
      remaining[receiverIdx] = receiver.copyWith(
        allocationPercent: (receiver.allocationPercent + freedPct)
            .clamp(0.0, 100.0),
      );
    }

    _envelopes = remaining;

    _incomeSources = _incomeSources.map((src) {
      final next = Map<String, double>.from(src.sharesByEnvelopeId)
        ..remove(envelopeId);
      if (src.id == 'src_salary') {
        return src.copyWith(
          sharesByEnvelopeId: {
            for (final env in _envelopes) env.id: env.allocationPercent,
          },
        );
      }
      return src.copyWith(sharesByEnvelopeId: next);
    }).toList();

    notifyListeners();
    _persist();
    return true;
  }

  /// Flexible budget move supporting `'unallocated'` <-> any envelope or
  /// envelope <-> envelope without changing physical account balances!
  bool moveBudget({
    required String fromId,
    required String toId,
    required double amount,
    String? note,
  }) {
    if (fromId == toId || amount <= 0) return false;

    final String fromLabel;
    final String toLabel;

    if (fromId == 'unallocated') {
      if (_unallocatedPool < amount) return false;
      fromLabel = 'Unallocated';
      _unallocatedPool -= amount;
    } else {
      final fromEnv = envelopeById(fromId);
      if (fromEnv.currentBalance < amount) return false;
      fromLabel = fromEnv.name;
      _envelopes = _envelopes.map((env) {
        if (env.id != fromEnv.id) return env;
        return env.copyWith(currentBalance: env.currentBalance - amount);
      }).toList();
    }

    if (toId == 'unallocated') {
      toLabel = 'Unallocated';
      _unallocatedPool += amount;
    } else {
      final toEnv = envelopeById(toId);
      toLabel = toEnv.name;
      _envelopes = _envelopes.map((env) {
        if (env.id != toEnv.id) return env;
        return env.copyWith(currentBalance: env.currentBalance + amount);
      }).toList();
    }

    _transactions.insert(
      0,
      BudgetTransaction(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        title: 'Budget move',
        envelopeId: toId,
        category: '$fromLabel → $toLabel',
        amount: amount,
        isIncome: true,
        timestamp: DateTime.now(),
        source: TransactionSource.transfer,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
      ),
    );

    notifyListeners();
    _persist();
    return true;
  }

  /// Backwards-compatible wrapper for moving funds directly between envelopes.
  bool transferBetweenEnvelopes({
    required String fromEnvelopeId,
    required String toEnvelopeId,
    required double amount,
    String? note,
  }) {
    return moveBudget(
      fromId: fromEnvelopeId,
      toId: toEnvelopeId,
      amount: amount,
      note: note,
    );
  }

  /// Deletes a transaction and cleanly reverses its effect on balances.
  void deleteTransaction(String txId) {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    final tx = _transactions.removeAt(idx);

    if (tx.source == TransactionSource.accountTransfer) {
      if (tx.accountId != null && tx.toAccountId != null) {
        _accounts = _accounts.map((acc) {
          if (acc.id == tx.accountId) {
            return acc.copyWith(balance: acc.balance + tx.amount);
          }
          if (acc.id == tx.toAccountId) {
            return acc.copyWith(balance: acc.balance - tx.amount);
          }
          return acc;
        }).toList();
      }
      notifyListeners();
      _persist();
      return;
    }

    if (tx.isIncome) {
      if (tx.allocationBreakdown != null) {
        double allocatedSum = 0.0;
        _envelopes = _envelopes.map((env) {
          final part = tx.allocationBreakdown![env.id] ?? 0.0;
          allocatedSum += part;
          return env.copyWith(currentBalance: env.currentBalance - part);
        }).toList();
        if (tx.source == TransactionSource.transfer) {
          // Restore unallocated pool when reversing an unallocated split move
          _unallocatedPool += allocatedSum;
        } else {
          final remainder = (tx.amount - allocatedSum).clamp(0.0, tx.amount);
          _unallocatedPool =
              (_unallocatedPool - remainder).clamp(0.0, double.infinity);
        }
      } else if (tx.envelopeId == 'unallocated') {
        _unallocatedPool =
            (_unallocatedPool - tx.amount).clamp(0.0, double.infinity);
      } else {
        _envelopes = _envelopes.map((env) {
          if (env.id != tx.envelopeId) return env;
          return env.copyWith(currentBalance: env.currentBalance - tx.amount);
        }).toList();
      }

      if (tx.source != TransactionSource.transfer && tx.accountId != null) {
        _accounts = _accounts.map((acc) {
          if (acc.id != tx.accountId) return acc;
          return acc.copyWith(balance: acc.balance - tx.amount);
        }).toList();
      }
    } else {
      // Restore deducted expense back to its envelope AND payment account
      _envelopes = _envelopes.map((env) {
        if (env.id != tx.envelopeId) return env;
        return env.copyWith(currentBalance: env.currentBalance + tx.amount);
      }).toList();

      final accId = tx.accountId ?? primaryAccount.id;
      _accounts = _accounts.map((acc) {
        if (acc.id != accId) return acc;
        return acc.copyWith(balance: acc.balance + tx.amount);
      }).toList();
    }

    notifyListeners();
    _persist();
  }

  /// Real-time Spending Check decision engine (§3.1.5 + `10/Spending Check.png`).
  /// Checks BOTH the chosen envelope AND payment account (plus 7-day burn buffer)
  /// without moving any money.
  SpendingCheckDecision evaluateSpendingCheck({
    required String envelopeId,
    required double amount,
    String? accountId,
  }) {
    final env = envelopeById(envelopeId);
    final acc = accountId != null ? accountById(accountId) : primaryAccount;

    final envRemaining = env.currentBalance - amount;
    final accRemaining = acc.balance - amount;

    final dailyBurn = CashFlowForecastEngine.estimateDailyBurnRate(
      envelope: env,
      transactions: _transactions,
    );
    final projectedDay7 = envRemaining - (dailyBurn * 7);

    final envShort = envRemaining < 0;
    final accShort = accRemaining < 0;

    if (envShort && accShort) {
      return SpendingCheckDecision(
        status: SpendingDecisionStatus.deficit,
        envelope: env,
        account: acc,
        requestedAmount: amount,
        remainingAfterPurchase: envRemaining,
        accountRemainingAfterPurchase: accRemaining,
        projectedDay7AfterPurchase: projectedDay7,
        headline: 'Both account and envelope fall short',
        explanation:
            'Short by ${formatCurrency(-envRemaining, currency: _currency)} in "${env.name}" and ${formatCurrency(-accRemaining, currency: _currency)} in "${acc.name}".',
        guidanceText:
            'Delay this expense, choose another account, or move budget before paying.',
      );
    }

    if (accShort) {
      return SpendingCheckDecision(
        status: SpendingDecisionStatus.deficit,
        envelope: env,
        account: acc,
        requestedAmount: amount,
        remainingAfterPurchase: envRemaining,
        accountRemainingAfterPurchase: accRemaining,
        projectedDay7AfterPurchase: projectedDay7,
        headline: 'Your account falls short',
        explanation:
            'After a proposed payment of ${formatCurrency(amount, currency: _currency, includeDecimals: true)}, "${acc.name}" is short by ${formatCurrency(-accRemaining, currency: _currency, includeDecimals: true)}.',
        guidanceText: 'Choose another account or transfer funds.',
      );
    }

    if (envShort) {
      return SpendingCheckDecision(
        status: SpendingDecisionStatus.deficit,
        envelope: env,
        account: acc,
        requestedAmount: amount,
        remainingAfterPurchase: envRemaining,
        accountRemainingAfterPurchase: accRemaining,
        projectedDay7AfterPurchase: projectedDay7,
        headline: 'Your envelope falls short',
        explanation:
            'Your account has funds, but "${env.name}" is short by ${formatCurrency(-envRemaining, currency: _currency, includeDecimals: true)}.',
        guidanceText:
            'Move budget from Unallocated or another envelope before spending.',
      );
    }

    if (projectedDay7 < 0 ||
        (env.targetAllocation > 0 && envRemaining < env.targetAllocation * 0.15)) {
      return SpendingCheckDecision(
        status: SpendingDecisionStatus.caution,
        envelope: env,
        account: acc,
        requestedAmount: amount,
        remainingAfterPurchase: envRemaining,
        accountRemainingAfterPurchase: accRemaining,
        projectedDay7AfterPurchase: projectedDay7,
        headline: 'Covered, but tight over 7 days',
        explanation:
            '${formatCurrency(envRemaining, currency: _currency)} stays in "${env.name}", with a projected 7-day buffer of ${formatCurrency(projectedDay7, currency: _currency)}.',
        guidanceText:
            'You can pay today, but pace spending in "${env.name}" for the rest of the week.',
      );
    }

    return SpendingCheckDecision(
      status: SpendingDecisionStatus.safe,
      envelope: env,
      account: acc,
      requestedAmount: amount,
      remainingAfterPurchase: envRemaining,
      accountRemainingAfterPurchase: accRemaining,
      projectedDay7AfterPurchase: projectedDay7,
      headline: 'You can afford this',
      explanation:
          'Both "${env.name}" and "${acc.name}" comfortably cover this payment.',
      guidanceText:
          'Your 7-day forecast remains healthy (${formatCurrency(projectedDay7, currency: _currency)} projected).',
    );
  }

  void setHideBalances(bool value) {
    if (_hideBalances == value) return;
    _hideBalances = value;
    notifyListeners();
    _persist();
  }

  void updatePreferences({
    String? currency,
    String? cycleStartDay,
    int? alertThresholdPercent,
  }) {
    if (currency != null) _currency = currency;
    if (cycleStartDay != null) _cycleStartDay = cycleStartDay;
    if (alertThresholdPercent != null) {
      _alertThresholdPercent = alertThresholdPercent;
    }
    notifyListeners();
    _persist();
  }

  /// Resets in-memory state cleanly for unit/widget tests.
  void resetForTesting() {
    _loadDefaultSeed();
    _currency = 'PKR';
    _cycleStartDay = '1st of month';
    _alertThresholdPercent = 80;
    _hideBalances = false;
    _initialized = true;
    notifyListeners();
  }
}
