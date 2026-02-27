import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/exam.dart';

class ExamApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;
  final String baseUrl;

  const ExamApiService({this.baseUrl = defaultBaseUrl});

  Future<List<Exam>> fetchExams() async {
    final uri = Uri.parse("$baseUrl/api/v1/exams");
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
        .map(Exam.fromJson)
        .toList();
  }

  Future<Map<String, dynamic>> fetchExamDetail({required int examId}) async {
    final uri = Uri.parse("$baseUrl/api/v1/exams/$examId");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw Exception("Phản hồi chi tiết bài kiểm tra không hợp lệ.");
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
}
