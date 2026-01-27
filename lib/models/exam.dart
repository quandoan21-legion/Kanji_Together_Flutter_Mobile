class Exam {
  final int id;
  final String name;
  final int? totalQuestion;

  const Exam({
    required this.id,
    required this.name,
    this.totalQuestion,
  });

  factory Exam.fromJson(Map<String, dynamic> json) {
    final questions = json["questions"];
    final questionsCount =
        questions is List ? questions.length : null;
    return Exam(
      id: _toInt(json["id"]),
      name: (json["name"] ?? "").toString(),
      totalQuestion: _toNullableInt(
        json["totalQuestion"] ??
            json["total_questions"] ??
            json["total_question"] ??
            questionsCount,
      ),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  static int? _toNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }
}
