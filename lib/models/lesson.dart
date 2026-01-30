class LessonSummary {
  final int id;
  final int jlpt;
  final String description;

  const LessonSummary({
    required this.id,
    required this.jlpt,
    required this.description,
  });

  factory LessonSummary.fromJson(Map<String, dynamic> json) {
    return LessonSummary(
      id: _parseInt(json["id"]) ?? 0,
      jlpt: _parseInt(json["jlpt"]) ?? 0,
      description: (json["lesson_description"] ??
              json["lessonDescription"] ??
              "")
          .toString(),
    );
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "");
  }
}

class LessonDetail {
  final int id;
  final String kanji;
  final int jlpt;
  final String status;
  final DateTime? createdAt;
  final DateTime? editedAt;
  final int? createdBy;
  final int? editedBy;
  final List<KanjiLite> kanjiList;
  final String description;
  final List<int> kanjiIds;
  final List<int> examIds;

  const LessonDetail({
    required this.id,
    required this.kanji,
    required this.jlpt,
    required this.status,
    required this.createdAt,
    required this.editedAt,
    required this.createdBy,
    required this.editedBy,
    required this.kanjiList,
    required this.description,
    required this.kanjiIds,
    required this.examIds,
  });

  factory LessonDetail.fromJson(Map<String, dynamic> json) {
    final kanjiListRaw = json["kanjiList"];
    final kanjiList = kanjiListRaw is List
        ? kanjiListRaw
            .whereType<Map<String, dynamic>>()
            .map(KanjiLite.fromJson)
            .toList()
        : <KanjiLite>[];
    return LessonDetail(
      id: _parseInt(json["id"]) ?? 0,
      kanji: (json["kanji"] ?? "").toString(),
      jlpt: _parseInt(json["jlpt"]) ?? 0,
      status: (json["status"] ?? "").toString(),
      createdAt: _parseDate(json["createAt"] ?? json["createdAt"]),
      editedAt: _parseDate(json["editAt"] ?? json["editedAt"]),
      createdBy: _parseInt(json["createBy"] ?? json["createdBy"]),
      editedBy: _parseInt(json["editBy"] ?? json["editedBy"]),
      kanjiList: kanjiList,
      description: (json["lesson_description"] ??
              json["lessonDescription"] ??
              "")
          .toString(),
      kanjiIds: _parseIntList(json["kanji_ids"]),
      examIds: _parseIntList(json["exam_ids"]),
    );
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "");
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static List<int> _parseIntList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => _parseInt(item))
          .whereType<int>()
          .toList();
    }
    return const [];
  }
}

class KanjiLite {
  final int id;
  final String kanji;
  final int jlpt;

  const KanjiLite({
    required this.id,
    required this.kanji,
    required this.jlpt,
  });

  factory KanjiLite.fromJson(Map<String, dynamic> json) {
    return KanjiLite(
      id: LessonDetail._parseInt(json["id"]) ?? 0,
      kanji: (json["kanji"] ?? "").toString(),
      jlpt: LessonDetail._parseInt(json["jlpt"]) ?? 0,
    );
  }
}
