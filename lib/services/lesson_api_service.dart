import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/lesson.dart';

class LessonApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;
  final String baseUrl;

  const LessonApiService({this.baseUrl = defaultBaseUrl});

  Future<List<LessonSummary>> fetchLessons() async {
    final uri = Uri.parse("$baseUrl/api/v1/lessons");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final list = _extractLessonList(decoded);
    return list
        .whereType<Map<String, dynamic>>()
        .map(LessonSummary.fromJson)
        .toList();
  }

  Future<LessonDetail> fetchLessonDetail({required int lessonId}) async {
    final uri = Uri.parse("$baseUrl/api/v1/lessons/$lessonId");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final data = _extractLessonDetail(decoded);
    if (data == null) {
      throw Exception("Phản hồi chi tiết bài học không hợp lệ.");
    }
    return LessonDetail.fromJson(data);
  }

  List<dynamic> _extractLessonList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) {
        final lessons = data["lessons"];
        if (lessons is List) return lessons;
      }
      final lessons = decoded["lessons"];
      if (lessons is List) return lessons;
      if (data is List) return data;
    }
    return [];
  }

  Map<String, dynamic>? _extractLessonDetail(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }
    return null;
  }
}
