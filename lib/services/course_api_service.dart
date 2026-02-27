import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/course.dart';

class CourseApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;
  final String baseUrl;

  const CourseApiService({this.baseUrl = defaultBaseUrl});

  Future<List<Course>> fetchCourses() async {
    final uri = Uri.parse("$baseUrl/api/v1/courses");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final list = _extractCourseList(decoded);
    return list
        .whereType<Map<String, dynamic>>()
        .map(Course.fromJson)
        .toList();
  }

  Future<Course> fetchCourseDetail({required int id}) async {
    final uri = Uri.parse("$baseUrl/api/v1/courses/$id");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final data = _extractCourseDetail(decoded);
    if (data == null) {
      throw Exception("Phản hồi chi tiết khóa học không hợp lệ.");
    }
    return Course.fromJson(data);
  }

  List<dynamic> _extractCourseList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is List) return data;
      if (data is Map<String, dynamic>) {
        final content = data["content"];
        if (content is List) return content;
      }
      final content = decoded["content"];
      if (content is List) return content;
    }
    return [];
  }

  Map<String, dynamic>? _extractCourseDetail(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }
    return null;
  }
}
