import 'package:flutter/material.dart';

/// How a transaction entered Budget Mate.
enum TransactionSource {
  manual,
  ocrReceipt,
  autoSplit,
  transfer,
  accountTransfer,
  openingBalance,
}

/// Curated constant icon registry for default & custom user-created envelopes
/// (keeps Flutter icon tree-shaking 100% happy with constant IconData entries).
class EnvelopeIcons {
  EnvelopeIcons._();

  static const List<({String key, String label, IconData icon})> catalog = [
    (key: 'person', label: 'Personal', icon: Icons.person_rounded),
    (key: 'family', label: 'Family', icon: Icons.favorite_rounded),
    (key: 'savings', label: 'Savings', icon: Icons.trending_up_rounded),
    (key: 'shield', label: 'Emergency', icon: Icons.shield_rounded),
    (key: 'school', label: 'Education', icon: Icons.school_rounded),
    (key: 'travel', label: 'Travel', icon: Icons.flight_takeoff_rounded),
    (key: 'car', label: 'Transport', icon: Icons.directions_car_rounded),
    (key: 'home', label: 'Housing', icon: Icons.home_rounded),
    (key: 'tech', label: 'Tech', icon: Icons.laptop_mac_rounded),
    (key: 'charity', label: 'Charity', icon: Icons.volunteer_activism_rounded),
    (key: 'health', label: 'Health', icon: Icons.medical_services_rounded),
    (key: 'shopping', label: 'Shopping', icon: Icons.shopping_bag_rounded),
    (key: 'fitness', label: 'Fitness', icon: Icons.fitness_center_rounded),
    (key: 'business', label: 'Business', icon: Icons.work_rounded),
  ];

  /// Cohesive Royal Indigo Web/Companion swatches matching `Web/Overview.png`.
  static const List<Color> colorSwatches = [
    Color(0xFF3E52DC), // Royal Indigo
    Color(0xFF0D9488), // Family Emerald Teal
    Color(0xFF3B82F6), // Savings Cobalt
    Color(0xFFF59E0B), // Emergency Amber
    Color(0xFF059669), // Forest Emerald
    Color(0xFFB91C1C), // Crimson Rose
    Color(0xFF6366F1), // Violet Indigo
    Color(0xFF475569), // Slate Steel
  ];

  static IconData fromKey(String key) {
    for (final entry in catalog) {
      if (entry.key == key) return entry.icon;
    }
    return Icons.account_balance_wallet_rounded;
  }

  static String defaultKeyForId(String id) {
    switch (id) {
      case 'env_personal':
        return 'person';
      case 'env_family':
        return 'family';
      case 'env_savings':
        return 'savings';
      case 'env_emergency':
        return 'shield';
      default:
        return 'savings';
    }
  }
}

/// Real cash/bank account where money is physically held (`04/Accounts.png`).
class BudgetAccount {
  final String id;
  final String name;
  final double balance;
  final double openingBalance;
  final DateTime createdAt;

  const BudgetAccount({
    required this.id,
    required this.name,
    required this.balance,
    this.openingBalance = 0.0,
    required this.createdAt,
  });

  bool get isOverdrawn => balance < 0;

  BudgetAccount copyWith({
    String? id,
    String? name,
    double? balance,
    double? openingBalance,
    DateTime? createdAt,
  }) {
    return BudgetAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'balance': balance,
      'openingBalance': openingBalance,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory BudgetAccount.fromJson(Map<String, dynamic> json) {
    return BudgetAccount(
      id: json['id'] as String? ?? 'acc_bank',
      name: json['name'] as String? ?? 'Bank account',
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      openingBalance: (json['openingBalance'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Per-income-source percentage split configuration (`06/Allocation rules.png`).
class IncomeSourceRule {
  final String id;
  final String name;
  final Map<String, double> sharesByEnvelopeId;

  const IncomeSourceRule({
    required this.id,
    required this.name,
    required this.sharesByEnvelopeId,
  });

  double get totalAssignedPercent =>
      sharesByEnvelopeId.values.fold<double>(0.0, (s, v) => s + v);

  double get unallocatedPercent =>
      (100.0 - totalAssignedPercent).clamp(0.0, 100.0);

  IncomeSourceRule copyWith({
    String? id,
    String? name,
    Map<String, double>? sharesByEnvelopeId,
  }) {
    return IncomeSourceRule(
      id: id ?? this.id,
      name: name ?? this.name,
      sharesByEnvelopeId: sharesByEnvelopeId ?? this.sharesByEnvelopeId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'sharesByEnvelopeId': sharesByEnvelopeId,
    };
  }

  factory IncomeSourceRule.fromJson(Map<String, dynamic> json) {
    final raw = json['sharesByEnvelopeId'];
    final shares = <String, double>{};
    if (raw is Map<String, dynamic>) {
      raw.forEach((k, v) {
        shares[k] = (v as num).toDouble();
      });
    }
    return IncomeSourceRule(
      id: json['id'] as String? ?? 'src_salary',
      name: json['name'] as String? ?? 'Salary',
      sharesByEnvelopeId: shares,
    );
  }
}

/// Purpose-based budget envelope model supporting both core & unlimited custom
/// user-defined envelopes (§3.1.1).
class BudgetEnvelope {
  final String id;
  final String name;
  final double currentBalance;
  final double targetAllocation;
  final double allocationPercent;
  final Color accentColor;
  final String iconKey;
  final String categoryNote;
  final bool isProtected;
  final bool isCustom;

  const BudgetEnvelope({
    required this.id,
    required this.name,
    required this.currentBalance,
    required this.targetAllocation,
    required this.allocationPercent,
    required this.accentColor,
    required this.iconKey,
    required this.categoryNote,
    this.isProtected = false,
    this.isCustom = false,
  });

  IconData get icon => EnvelopeIcons.fromKey(iconKey);

  double get percentageRemaining => targetAllocation > 0
      ? (currentBalance / targetAllocation).clamp(0.0, 1.0)
      : 0.0;

  bool get isOverdrawn => currentBalance < 0;

  bool get isLow =>
      targetAllocation > 0 && currentBalance >= 0 && percentageRemaining < 0.20;

  BudgetEnvelope copyWith({
    String? id,
    String? name,
    double? currentBalance,
    double? targetAllocation,
    double? allocationPercent,
    Color? accentColor,
    String? iconKey,
    String? categoryNote,
    bool? isProtected,
    bool? isCustom,
  }) {
    return BudgetEnvelope(
      id: id ?? this.id,
      name: name ?? this.name,
      currentBalance: currentBalance ?? this.currentBalance,
      targetAllocation: targetAllocation ?? this.targetAllocation,
      allocationPercent: allocationPercent ?? this.allocationPercent,
      accentColor: accentColor ?? this.accentColor,
      iconKey: iconKey ?? this.iconKey,
      categoryNote: categoryNote ?? this.categoryNote,
      isProtected: isProtected ?? this.isProtected,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'currentBalance': currentBalance,
      'targetAllocation': targetAllocation,
      'allocationPercent': allocationPercent,
      'accentColor': accentColor.toARGB32(),
      'iconKey': iconKey,
      'categoryNote': categoryNote,
      'isProtected': isProtected,
      'isCustom': isCustom,
    };
  }

  factory BudgetEnvelope.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'env_personal';
    return BudgetEnvelope(
      id: id,
      name: json['name'] as String? ?? 'Envelope',
      currentBalance: (json['currentBalance'] as num?)?.toDouble() ?? 0.0,
      targetAllocation: (json['targetAllocation'] as num?)?.toDouble() ?? 0.0,
      allocationPercent: (json['allocationPercent'] as num?)?.toDouble() ?? 25.0,
      accentColor: Color(
        (json['accentColor'] as num?)?.toInt() ?? 0xFF3E52DC,
      ),
      iconKey: json['iconKey'] as String? ?? EnvelopeIcons.defaultKeyForId(id),
      categoryNote: json['categoryNote'] as String? ?? '',
      isProtected: json['isProtected'] as bool? ?? false,
      isCustom: json['isCustom'] as bool? ?? !id.startsWith('env_'),
    );
  }
}

/// Real timestamped financial transaction supporting manual logging,
/// OCR receipt attachments, automatic income splits, account transfers,
/// budget moves, opening balances, and Family Support tracking.
class BudgetTransaction {
  final String id;
  final String title;
  final String envelopeId;
  final String category;
  final double amount;
  final bool isIncome;
  final DateTime timestamp;
  final TransactionSource source;
  final String? receiptImagePath;
  final String? recipient;
  final String? note;
  final Map<String, double>? allocationBreakdown;
  final String? accountId;
  final String? toAccountId;

  const BudgetTransaction({
    required this.id,
    required this.title,
    required this.envelopeId,
    required this.category,
    required this.amount,
    required this.isIncome,
    required this.timestamp,
    this.source = TransactionSource.manual,
    this.receiptImagePath,
    this.recipient,
    this.note,
    this.allocationBreakdown,
    this.accountId,
    this.toAccountId,
  });

  /// True for neutral ledger events (opening balances, account transfers,
  /// envelope budget moves) that stay out of monthly earned income & expenses.
  bool get isNeutralMove =>
      source == TransactionSource.transfer ||
      source == TransactionSource.accountTransfer ||
      source == TransactionSource.openingBalance;

  /// Compact Ledger date stamp like `12 Dec` (`03/Overview.png`, `09/History.png`).
  String get shortLedgerDate {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = timestamp.day.toString().padLeft(2, '0');
    return '$day ${months[timestamp.month - 1]}';
  }

  String get formattedTime {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final diff = today.difference(txDay).inDays;

    final hour12 = timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12;
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final period = timestamp.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour12:$minute $period';

    if (diff == 0) return 'Today, $timeStr';
    if (diff == 1) return 'Yesterday, $timeStr';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${timestamp.day} ${months[timestamp.month - 1]}, $timeStr';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'envelopeId': envelopeId,
      'category': category,
      'amount': amount,
      'isIncome': isIncome,
      'timestamp': timestamp.toIso8601String(),
      'source': source.name,
      'receiptImagePath': receiptImagePath,
      'recipient': recipient,
      'note': note,
      'allocationBreakdown': allocationBreakdown,
      'accountId': accountId,
      'toAccountId': toAccountId,
    };
  }

  factory BudgetTransaction.fromJson(Map<String, dynamic> json) {
    final sourceStr = json['source'] as String? ?? 'manual';
    final parsedSource = TransactionSource.values.firstWhere(
      (e) => e.name == sourceStr,
      orElse: () => TransactionSource.manual,
    );

    Map<String, double>? breakdown;
    final rawBreakdown = json['allocationBreakdown'];
    if (rawBreakdown is Map<String, dynamic>) {
      breakdown = rawBreakdown.map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      );
    }

    return BudgetTransaction(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Transaction',
      envelopeId: json['envelopeId'] as String? ?? 'env_personal',
      category: json['category'] as String? ?? 'Personal Needs',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      isIncome: json['isIncome'] as bool? ?? false,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      source: parsedSource,
      receiptImagePath: json['receiptImagePath'] as String?,
      recipient: json['recipient'] as String?,
      note: json['note'] as String?,
      allocationBreakdown: breakdown,
      accountId: json['accountId'] as String?,
      toAccountId: json['toAccountId'] as String?,
    );
  }
}

/// Real-time decision output for the Spending Check evaluator (§3.1.5 + `10/Spending Check.png`).
enum SpendingDecisionStatus { safe, caution, deficit }

class SpendingCheckDecision {
  final SpendingDecisionStatus status;
  final BudgetEnvelope envelope;
  final BudgetAccount? account;
  final double requestedAmount;
  final double remainingAfterPurchase;
  final double? accountRemainingAfterPurchase;
  final double projectedDay7AfterPurchase;
  final String headline;
  final String explanation;
  final String guidanceText;

  const SpendingCheckDecision({
    required this.status,
    required this.envelope,
    this.account,
    required this.requestedAmount,
    required this.remainingAfterPurchase,
    this.accountRemainingAfterPurchase,
    required this.projectedDay7AfterPurchase,
    required this.headline,
    required this.explanation,
    this.guidanceText = '',
  });

  bool get isEnvelopeShort => remainingAfterPurchase < 0;
  bool get isAccountShort =>
      accountRemainingAfterPurchase != null &&
      accountRemainingAfterPurchase! < 0;
  bool get isAffordable => status != SpendingDecisionStatus.deficit;
}

/// Single day projection point for cash-flow charts (§3.1.4).
class ForecastDayPoint {
  final int dayIndex;
  final DateTime date;
  final String shortLabel;
  final double projectedBalance;

  const ForecastDayPoint({
    required this.dayIndex,
    required this.date,
    required this.shortLabel,
    required this.projectedBalance,
  });
}

/// Envelope-level cash-flow forecast result (§3.1.4).
class EnvelopeForecast {
  final BudgetEnvelope envelope;
  final double dailyBurnRate;
  final double projectedEndBalance;
  final int? shortfallDay;
  final bool isTight;
  final List<ForecastDayPoint> points;

  const EnvelopeForecast({
    required this.envelope,
    required this.dailyBurnRate,
    required this.projectedEndBalance,
    required this.shortfallDay,
    required this.isTight,
    required this.points,
  });

  bool get hasShortfallRisk => shortfallDay != null;
}

/// Overall aggregated 7 or 14-day forecast across all envelopes.
class CashFlowForecastSummary {
  final int horizonDays;
  final double currentTotalBalance;
  final double projectedEndTotalBalance;
  final double totalDailyBurnRate;
  final List<ForecastDayPoint> totalPoints;
  final List<EnvelopeForecast> envelopeForecasts;

  const CashFlowForecastSummary({
    required this.horizonDays,
    required this.currentTotalBalance,
    required this.projectedEndTotalBalance,
    required this.totalDailyBurnRate,
    required this.totalPoints,
    required this.envelopeForecasts,
  });

  List<EnvelopeForecast> get atRiskEnvelopes => envelopeForecasts
      .where((f) => f.hasShortfallRisk || f.isTight)
      .toList();

  bool get hasAnyShortfall =>
      envelopeForecasts.any((f) => f.hasShortfallRisk);
}

/// Current period header like `December 2026 · PKR` (`Web/Overview.png`).
String formatLedgerPeriod(String currency, {DateTime? now}) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final dt = now ?? DateTime.now();
  return '${months[dt.month - 1]} ${dt.year}  ·  $currency';
}

/// Consistent currency formatter across the app.
String formatCurrency(
  double amount, {
  String currency = 'PKR',
  bool hidden = false,
  bool compact = false,
  bool includeCurrency = true,
  bool includeDecimals = false,
}) {
  if (hidden) {
    return includeCurrency ? '$currency ••••••' : '••••••';
  }

  final isNeg = amount < 0;
  final absVal = amount.abs();
  final sign = isNeg ? '-' : '';

  if (compact) {
    if (absVal >= 1000000) {
      return '$sign${(absVal / 1000000).toStringAsFixed(1)}M';
    }
    if (absVal >= 1000) {
      return '$sign${(absVal / 1000).toStringAsFixed(absVal >= 10000 ? 0 : 1)}k';
    }
    return '$sign${absVal.toStringAsFixed(0)}';
  }

  final fixed = absVal.toStringAsFixed(includeDecimals ? 2 : 0);
  final parts = fixed.split('.');
  final groupedInt = parts[0].replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  final formatted =
      parts.length > 1 ? '$groupedInt.${parts[1]}' : groupedInt;

  if (!includeCurrency) return '$sign$formatted';
  return '$sign$currency $formatted';
}
