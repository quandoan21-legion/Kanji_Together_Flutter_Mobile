class KanjiAttemptSummary {
  final int total;
  final int correct;
  final int wrong;

  const KanjiAttemptSummary({
    required this.total,
    required this.correct,
    required this.wrong,
  });

  factory KanjiAttemptSummary.fromAttempts(List<dynamic> attempts) {
    var correct = 0;
    for (final attempt in attempts) {
      if (attempt is! Map<String, dynamic>) continue;
      final raw = attempt["isCorrect"] ?? attempt["is_correct"];
      final isCorrect = _parseBool(raw);
      if (isCorrect) {
        correct += 1;
      }
    }
    final total = attempts.length;
    return KanjiAttemptSummary(
      total: total,
      correct: correct,
      wrong: total - correct,
    );
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == "true";
    }
    if (value is num) {
      return value != 0;
    }
    return false;
  }
}
