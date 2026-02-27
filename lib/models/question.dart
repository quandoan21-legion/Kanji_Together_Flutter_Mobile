class Question {
  final int id;
  final String questionType;
  final String questionText;
  final String correctAnswer;
  final String wrongAnswer1;
  final String wrongAnswer2;
  final String wrongAnswer3;
  final int? examId;

  const Question({
    required this.id,
    required this.questionType,
    required this.questionText,
    required this.correctAnswer,
    required this.wrongAnswer1,
    required this.wrongAnswer2,
    required this.wrongAnswer3,
    this.examId,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: _parseId(json["id"] ?? json["question_id"] ?? json["questionId"]),
      questionType:
          (json["question_type"] ?? json["questionType"] ?? "").toString(),
      questionText:
          (json["question_text"] ?? json["questionText"] ?? "").toString(),
      correctAnswer:
          (json["correct_answer"] ?? json["correctAnswer"] ?? "").toString(),
      wrongAnswer1:
          (json["wrong_answer_1"] ??
                  json["wrong_answer1"] ??
                  json["wrongAnswer1"] ??
                  "")
              .toString(),
      wrongAnswer2:
          (json["wrong_answer_2"] ??
                  json["wrong_answer2"] ??
                  json["wrongAnswer2"] ??
                  "")
              .toString(),
      wrongAnswer3:
          (json["wrong_answer_3"] ??
                  json["wrong_answer3"] ??
                  json["wrongAnswer3"] ??
                  "")
              .toString(),
      examId: _parseId(json["exam_id"] ?? json["examId"]),
    );
  }

  List<String> get allAnswers => [
        correctAnswer,
        wrongAnswer1,
        wrongAnswer2,
        wrongAnswer3,
      ];

  static int _parseId(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }
}
