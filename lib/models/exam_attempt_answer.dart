class ExamAttemptAnswer {
  final int id;
  final int examResultId;
  final int userId;
  final int questionId;
  final int? selectedAnswerId;
  final String? selectedAnswer;
  final bool isCorrect;
  final int timeTakenMs;
  final DateTime? answeredAt;

  const ExamAttemptAnswer({
    required this.id,
    required this.examResultId,
    required this.userId,
    required this.questionId,
    required this.selectedAnswerId,
    required this.selectedAnswer,
    required this.isCorrect,
    required this.timeTakenMs,
    required this.answeredAt,
  });

  factory ExamAttemptAnswer.fromJson(Map<String, dynamic> json) {
    return ExamAttemptAnswer(
      id: _parseInt(_pick(json, "id")),
      examResultId: _parseInt(_pick(json, "examResultId", "exam_result_id")),
      userId: _parseInt(_pick(json, "userId", "user_id")),
      questionId: _parseInt(_pick(json, "questionId", "question_id")),
      selectedAnswerId: _parseNullableInt(
        _pick(json, "selectedAnswerId", "selected_answer_id"),
      ),
      selectedAnswer:
          _pick(json, "selectedAnswer", "selected_answer")?.toString(),
      isCorrect: _pick(json, "isCorrect", "is_correct") == true,
      timeTakenMs:
          _parseInt(_pick(json, "timeTakenMs", "time_taken_ms")),
      answeredAt: _parseDateTime(
        _pick(json, "answeredAt", "answered_at"),
      ),
    );
  }

  static dynamic _pick(Map<String, dynamic> json, String key,
      [String? altKey]) {
    if (json.containsKey(key)) return json[key];
    if (altKey != null && json.containsKey(altKey)) return json[altKey];
    return null;
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
