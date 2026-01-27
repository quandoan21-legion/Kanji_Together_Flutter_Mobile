class KanjiMastery {
  final int kanjiId;
  final int masteryLevel;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime? nextReviewAt;

  const KanjiMastery({
    required this.kanjiId,
    required this.masteryLevel,
    required this.easeFactor,
    required this.intervalDays,
    required this.repetitions,
    required this.nextReviewAt,
  });

  factory KanjiMastery.fromJson(Map<String, dynamic> json) {
    return KanjiMastery(
      kanjiId: _parseInt(json["kanjiId"] ?? json["kanji_id"]),
      masteryLevel: _parseInt(json["masteryLevel"] ?? json["mastery_level"]),
      easeFactor: _parseDouble(json["easeFactor"] ?? json["ease_factor"]),
      intervalDays: _parseInt(json["intervalDays"] ?? json["interval_days"]),
      repetitions: _parseInt(json["repetitions"]),
      nextReviewAt: _parseDate(json["nextReviewAt"] ?? json["next_review_at"]),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  static double _parseDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? "") ?? 0;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    return DateTime.tryParse(value?.toString() ?? "");
  }
}
