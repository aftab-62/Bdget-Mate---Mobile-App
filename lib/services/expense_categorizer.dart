import '../models/budget_models.dart';

/// Rule-based Expense Categorization Engine (§3.1.3).
///
/// Suggests the best-matching purpose envelope from a transaction's vendor or
/// description in real time — dynamically checking user-created custom
/// envelopes first, then core rules.
class CategorizationSuggestion {
  final String envelopeId;
  final String envelopeName;
  final double confidence;
  final String? matchedKeyword;
  final String reason;

  const CategorizationSuggestion({
    required this.envelopeId,
    required this.envelopeName,
    required this.confidence,
    this.matchedKeyword,
    required this.reason,
  });
}

class ExpenseCategorizer {
  ExpenseCategorizer._();

  static const Map<String, List<String>> _keywordRules = {
    'env_family': [
      'mom',
      'mother',
      'ammi',
      'ami',
      'dad',
      'father',
      'abbu',
      'abu',
      'parents',
      'family',
      'household',
      'remittance',
      'allowance',
      'sister',
      'brother',
      'bhai',
      'tuition',
      'school fee',
      'university fee',
      'college fee',
      'home rent',
      'ghar',
      'walid',
      'kharcha',
      'support',
      'eid',
      'gift home',
    ],
    'env_emergency': [
      'emergency',
      'hospital',
      'doctor',
      'clinic',
      'urgent',
      'accident',
      'surgery',
      'dentist',
      'ambulance',
      'medical',
      'lab test',
      'x-ray',
      'car repair',
      'bike repair',
      'breakdown',
      'crisis',
      'plumber',
      'electrician',
    ],
    'env_savings': [
      'saving',
      'savings',
      'invest',
      'investment',
      'mutual fund',
      'meezan',
      'psx',
      'stock',
      'gold',
      'deposit',
      'profit',
      'goal',
      'laptop fund',
      'travel fund',
      'car fund',
      'reserve',
      'fixed deposit',
      'committee',
      'bc',
    ],
    'env_personal': [
      'grocery',
      'metro',
      'imtiaz',
      'alfatah',
      'carrefour',
      'hyperstar',
      'food',
      'foodpanda',
      'kfc',
      'mcdonald',
      'pizza',
      'burger',
      'biryani',
      'chai',
      'cafe',
      'coffee',
      'restaurant',
      'lunch',
      'dinner',
      'breakfast',
      'uber',
      'indrive',
      'careem',
      'yango',
      'petrol',
      'fuel',
      'pso',
      'shell',
      'total',
      'electricity',
      'wapda',
      'lesco',
      'gepco',
      'iesco',
      'kelectric',
      'gas',
      'sngpl',
      'internet',
      'ptcl',
      'nayatel',
      'stormfiber',
      'jazz',
      'zong',
      'ufone',
      'telenor',
      'bill',
      'utility',
      'daraz',
      'shopping',
      'clothes',
      'shoes',
      'gym',
      'barber',
      'haircut',
      'pharmacy',
      'netflix',
      'spotify',
      'mobile load',
      'package',
    ],
  };

  static const Map<String, String> _envelopeNames = {
    'env_personal': 'Personal Needs',
    'env_family': 'Family Support',
    'env_savings': 'Savings',
    'env_emergency': 'Emergency Fund',
  };

  /// Suggests the most appropriate envelope for [query] (vendor/description).
  /// Pass [availableEnvelopes] so custom user-created envelopes are matched dynamically.
  static CategorizationSuggestion? suggest(
    String query, {
    List<BudgetEnvelope>? availableEnvelopes,
  }) {
    final normalized = query.trim().toLowerCase();
    if (normalized.length < 2) return null;

    // 1. Check user-created custom envelopes first by matching words in name/note
    if (availableEnvelopes != null) {
      for (final env in availableEnvelopes.where((e) => e.isCustom)) {
        final tokens = '${env.name} ${env.categoryNote}'
            .toLowerCase()
            .split(RegExp(r'[^a-z0-9]+'))
            .where((t) => t.length >= 3);
        for (final token in tokens) {
          if (normalized.contains(token)) {
            return CategorizationSuggestion(
              envelopeId: env.id,
              envelopeName: env.name,
              confidence: 0.93,
              matchedKeyword: token,
              reason: 'Matched custom envelope "$token"',
            );
          }
        }
      }
    }

    String? bestEnvelope;
    String? bestKeyword;
    int bestScore = 0;

    // Prioritize Family Support & Emergency over generic terms if equally matched
    const checkOrder = [
      'env_family',
      'env_emergency',
      'env_savings',
      'env_personal',
    ];

    for (final envId in checkOrder) {
      final keywords = _keywordRules[envId]!;
      for (final keyword in keywords) {
        if (normalized.contains(keyword)) {
          // Exact phrase/longer keyword yields higher confidence
          final score = keyword.length * 10 + (normalized == keyword ? 25 : 0);
          if (score > bestScore) {
            bestScore = score;
            bestEnvelope = envId;
            bestKeyword = keyword;
          }
        }
      }
    }

    if (bestEnvelope != null && bestKeyword != null) {
      final confidence = bestScore >= 70
          ? 0.96
          : bestScore >= 45
          ? 0.91
          : 0.85;
      final name = _envelopeNames[bestEnvelope] ?? 'Personal Needs';
      return CategorizationSuggestion(
        envelopeId: bestEnvelope,
        envelopeName: name,
        confidence: confidence,
        matchedKeyword: bestKeyword,
        reason: 'Matched rule "$bestKeyword"',
      );
    }

    // Default fallback when user typed a meaningful vendor with no explicit rule
    if (normalized.length >= 4) {
      return const CategorizationSuggestion(
        envelopeId: 'env_personal',
        envelopeName: 'Personal Needs',
        confidence: 0.62,
        matchedKeyword: null,
        reason: 'Default everyday spending envelope',
      );
    }

    return null;
  }
}
