import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/exam_attempt_answer.dart';
import '../models/question.dart';

class QuestionApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;
  final String baseUrl;

  const QuestionApiService({this.baseUrl = defaultBaseUrl});

  Future<List<Question>> fetchQuestions({
    String? type,
    int? examId,
    String? keyword,
    int? page,
    int? size,
  }) async {
    final queryParameters = <String, String>{};
    if (type != null && type.trim().isNotEmpty) {
      queryParameters["type"] = type.trim();
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParameters["keyword"] = keyword.trim();
    }
    if (examId != null) {
      queryParameters["examId"] = examId.toString();
      queryParameters["exam_id"] = examId.toString();
    }
    if (page != null) {
      queryParameters["page"] = page.toString();
    }
    if (size != null) {
      queryParameters["size"] = size.toString();
    }

    final uri = Uri.parse("$baseUrl/api/v1/questions").replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );

    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final list = _extractList(decoded);
    return list
        .whereType<Map<String, dynamic>>()
        .map(Question.fromJson)
        .toList();
  }

  Future<List<Question>> fetchQuestionsByKanji({required int kanjiId}) async {
    final uri = Uri.parse("$baseUrl/api/v1/questions/kanji/$kanjiId");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final list = _extractList(decoded);
    return list
        .whereType<Map<String, dynamic>>()
        .map(Question.fromJson)
        .toList();
  }

  Future<Question> fetchQuestionById({required int id}) async {
    final uri = Uri.parse("$baseUrl/api/v1/questions/$id");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final data = _extractMap(decoded);
    if (data == null) {
      throw Exception("Missing question data.");
    }
    return Question.fromJson(data);
  }

  Future<void> submitQuestionAttempt({
    required int userId,
    required int questionId,
    required bool correct,
    required String selectedAnswer,
    required int timeSpentMs,
    required DateTime answeredAt,
  }) async {
    final payload = {
      "userId": userId,
      "questionId": questionId,
      "correct": correct,
      "selectedAnswer": selectedAnswer,
      "timeSpentMs": timeSpentMs,
      "answeredAt": answeredAt.toIso8601String(),
      "user_id": userId,
      "question_id": questionId,
      "is_correct": correct,
      "selected_answer": selectedAnswer,
      "time_spent_ms": timeSpentMs,
      "answered_at": answeredAt.toIso8601String(),
    };

    final res = await http.post(
      Uri.parse("$baseUrl/api/attempts"),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "ngrok-skip-browser-warning": "true",
      },
      body: jsonEncode(payload),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }
  }

  Future<void> submitAttemptsBatch({
    required List<Map<String, dynamic>> attempts,
  }) async {
    if (attempts.isEmpty) return;
    final payload = {"attempts": attempts};
    final res = await http.post(
      Uri.parse("$baseUrl/api/attempts/batch"),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "ngrok-skip-browser-warning": "true",
      },
      body: jsonEncode(payload),
    );

    debugPrint("Batch attempts response: ${res.statusCode} ${res.body}");

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }
  }

  Future<int> startExam({
    required int userId,
    required int examId,
    required int totalQuestion,
  }) async {
    final payload = {
      "user_id": userId,
      "exam_id": examId,
      "total_question": totalQuestion,
    };

    final res = await http.post(
      Uri.parse("$baseUrl/api/v1/exam-results/start"),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "ngrok-skip-browser-warning": "true",
      },
      body: jsonEncode(payload),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final id = _extractIdFromResponse(decoded);
    if (id == null) {
      throw Exception("Missing examResultId in response.");
    }
    return id;
  }

  Future<ExamAttemptAnswer> submitAnswer({
    required int examResultId,
    required int userId,
    required int questionId,
    required int selectedAnswerId,
    required int timeTakenMs,
    DateTime? answeredAt,
  }) async {
    final payload = {
      "examResultId": examResultId,
      "userId": userId,
      "questionId": questionId,
      "selectedAnswerId": selectedAnswerId,
      "timeTakenMs": timeTakenMs,
      if (answeredAt != null) "answeredAt": answeredAt.toIso8601String(),
      "exam_result_id": examResultId,
      "user_id": userId,
      "question_id": questionId,
      "selected_answer_id": selectedAnswerId,
      "time_taken_ms": timeTakenMs,
      if (answeredAt != null) "answered_at": answeredAt.toIso8601String(),
    };

    final res = await http.post(
      Uri.parse("$baseUrl/api/v1/exam-attempt-answers"),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "ngrok-skip-browser-warning": "true",
      },
      body: jsonEncode(payload),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final data = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{"data": decoded};
    return ExamAttemptAnswer.fromJson(
      data["data"] is Map<String, dynamic>
          ? data["data"] as Map<String, dynamic>
          : data,
    );
  }

  List<dynamic> _extractList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final content = decoded["content"];
      if (content is List) return content;
      final data = decoded["data"];
      if (data is List) return data;
      if (data is Map<String, dynamic>) {
        final innerContent = data["content"];
        if (innerContent is List) return innerContent;
      }
    }
    return [];
  }

  Map<String, dynamic>? _extractMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) return data;
      final content = decoded["content"];
      if (content is Map<String, dynamic>) return content;
      return decoded;
    }
    return null;
  }

  int? _extractIdFromResponse(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final direct = decoded["id"];
      if (direct is int) return direct;
      final data = decoded["data"];
      if (data is Map<String, dynamic>) {
        final id = data["id"];
        if (id is int) return id;
        return int.tryParse(id?.toString() ?? "");
      }
      return int.tryParse(direct?.toString() ?? "");
    }
    if (decoded is int) return decoded;
    return int.tryParse(decoded?.toString() ?? "");
  }
}
