import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/kanji_attempt_summary.dart';
import '../models/kanji_mastery.dart';

class KanjiApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;
  final String baseUrl;

  const KanjiApiService({this.baseUrl = defaultBaseUrl});

  Future<List<dynamic>> fetchKanjiList({
    String? search,
    int page = 0,
    int size = 20,
    int? createdBy,
  }) async {
    final trimmedSearch = search?.trim();
    final queryParams = <String, String>{
      "page": page.toString(),
      "size": size.toString(),
      "status": "ACTIVE",
    };
    if (createdBy != null) {
      queryParams["created_by"] = createdBy.toString();
      queryParams["createdBy"] = createdBy.toString();
    }
    if (trimmedSearch != null && trimmedSearch.isNotEmpty) {
      queryParams["search"] = trimmedSearch;
    }
    final uri = Uri.parse("$baseUrl/api/v1/kanjis")
        .replace(queryParameters: queryParams);
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    return _extractKanjiList(decoded);
  }

  Future<Map<String, dynamic>> fetchKanjiDetail({required int kanjiId}) async {
    final uri = Uri.parse("$baseUrl/api/v1/kanjis/$kanjiId");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    return _extractKanjiMap(decoded);
  }

  Future<KanjiAttemptSummary> fetchKanjiAttemptSummary({
    required int kanjiId,
    int? userId,
  }) async {
    final queryParams = <String, String>{};
    if (userId != null) {
      queryParams["userId"] = userId.toString();
    }
    final uri = Uri.parse("$baseUrl/api/kanji/$kanjiId/attempts").replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final attempts = _extractAttempts(decoded);
    return KanjiAttemptSummary.fromAttempts(attempts);
  }

  Future<int> createKanjiCharacter(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse("$baseUrl/api/v1/user/kanjis"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final id = _parseKanjiId(response.body);
      if (id != null) return id;
      throw Exception("Thiếu ID kanji trong phản hồi.");
    }
    throw Exception("HTTP ${response.statusCode}: ${response.body}");
  }

  Future<void> submitStory(Map<String, dynamic> data) async {
    debugPrint("Submitting kanji story...");
    debugPrint("Payload: ${jsonEncode(data)}");
    
    final response = await http.post(
      Uri.parse("$baseUrl/api/v1/kanji-stories"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );

    debugPrint("Story submission response: ${response.statusCode}");
    debugPrint("Response body: ${response.body}");

    if (response.statusCode == 201 || response.statusCode == 200) {
      return;
    }
    throw Exception("HTTP ${response.statusCode}: ${response.body}");
  }

  Future<int> createKanjiStory(Map<String, dynamic> data) async {
    debugPrint("Creating kanji story...");
    debugPrint("Payload: ${jsonEncode(data)}");
    
    final response = await http.post(
      Uri.parse("$baseUrl/api/v1/kanji-stories"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );

    debugPrint("Story creation response: ${response.statusCode}");
    debugPrint("Response body: ${response.body}");

    if (response.statusCode == 201 || response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final id = _parseIdFromData(decoded);
      if (id != null) return id;
      throw Exception("Thiếu ID truyện trong phản hồi.");
    }
    throw Exception("HTTP ${response.statusCode}: ${response.body}");
  }

  Future<void> updateKanjiStory(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse("$baseUrl/api/v1/kanji-stories/$id"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return;
    }
    throw Exception("HTTP ${response.statusCode}: ${response.body}");
  }

  Future<void> deleteKanjiStory(int id) async {
    final response = await http.delete(
      Uri.parse("$baseUrl/api/v1/kanji-stories/$id"),
    );

    if (response.statusCode == 200) {
      return;
    }
    throw Exception("HTTP ${response.statusCode}: ${response.body}");
  }

  Future<List<dynamic>> fetchKanjiStories() async {
    final uri = Uri.parse("$baseUrl/api/v1/kanji-stories");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    return _extractKanjiList(decoded);
  }

  Future<List<dynamic>> fetchKanjiStoriesApproved({int? kanjiId}) async {
    final queryParams = <String, String>{
      "status": "approved",
    };
    if (kanjiId != null) {
      queryParams["kanjiId"] = kanjiId.toString();
    }
    
    final uri = Uri.parse("$baseUrl/api/v1/kanji-stories")
        .replace(queryParameters: queryParams);
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    return _extractKanjiList(decoded);
  }

  Future<KanjiMastery?> fetchKanjiMastery({
    required int userId,
    required int kanjiId,
  }) async {
    final uri = Uri.parse("$baseUrl/api/users/$userId/kanji/$kanjiId/mastery");
    final res = await http.get(uri, headers: {
      "Accept": "application/json",
      "ngrok-skip-browser-warning": "true",
    });

    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    if (decoded is Map<String, dynamic>) {
      return KanjiMastery.fromJson(decoded);
    }
    return null;
  }

  Future<String> generateAiStory(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse("$baseUrl/api/v1/ai-kanji/generate"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final story = (decoded["data"]?["story"] ?? "").toString();
      if (story.isEmpty) {
        throw Exception("Empty story returned.");
      }
      return story;
    }
    throw Exception("HTTP ${response.statusCode}: ${response.body}");
  }

  List<dynamic> _extractKanjiList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) {
        final kanjis = data["kanjis"];
        if (kanjis is List) return kanjis;
      }
      if (data is List) return data;
    }
    return [];
  }

  List<dynamic> _extractAttempts(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final attempts = decoded["attempts"];
      if (attempts is List) return attempts;
      final data = decoded["data"];
      if (data is Map<String, dynamic>) {
        final inner = data["attempts"];
        if (inner is List) return inner;
      }
      if (data is List) return data;
    }
    return [];
  }

  Map<String, dynamic> _extractKanjiMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }
    return {};
  }

  int? _parseKanjiId(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final data = decoded["data"];
        if (data is Map<String, dynamic>) {
          final id = data["id"];
          if (id is int) return id;
          return int.tryParse(id?.toString() ?? "");
        }
        if (data is int) return data;
        final id = decoded["id"];
        if (id is int) return id;
        return int.tryParse(id?.toString() ?? "");
      }
    } catch (_) {}
    return null;
  }

  int? _parseIdFromData(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded["data"];
      if (data is Map<String, dynamic>) {
        final id = data["id"];
        if (id is int) return id;
        return int.tryParse(id?.toString() ?? "");
      }
      if (data is int) return data;
    }
    return null;
  }
}
