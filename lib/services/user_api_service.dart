// This service updates user profile data.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/auth_user.dart';

class UserApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;

  final String baseUrl;
  final http.Client _client;

  UserApiService({
    this.baseUrl = defaultBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<AuthUser> updateUser({
    required int id,
    required Map<String, dynamic> data,
    required String accessToken,
  }) async {
    final response = await _put(
      '/api/v1/users/$id',
      body: data,
      accessToken: accessToken,
    );

    final payload = _requireData(response);
    final user = payload['user'];
    if (user is Map<String, dynamic>) {
      return AuthUser.fromJson(user);
    }
    if (payload is Map<String, dynamic>) {
      return AuthUser.fromJson(payload);
    }
    throw UserApiException('Thiếu thông tin người dùng trong phản hồi.');
  }

  Future<Map<String, dynamic>> _put(
    String path, {
    required Map<String, dynamic> body,
    required String accessToken,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await _client.put(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(body),
    );

    final decoded = _decodeBody(response.body);
    if (decoded == null) {
      throw UserApiException('Phản hồi máy chủ không hợp lệ.');
    }

    final status = decoded['status'];
    final message = decoded['message'];

    if (response.statusCode == 401 || status == 401) {
      throw UserApiUnauthorized(message?.toString() ?? 'Không được phép.');
    }

    if (response.statusCode >= 400 || status is int && status >= 400) {
      throw UserApiException(message?.toString() ?? 'Yêu cầu thất bại.');
    }

    return decoded;
  }

  Map<String, dynamic>? _decodeBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  Map<String, dynamic> _requireData(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw UserApiException('Dữ liệu phản hồi không hợp lệ.');
  }
}

class UserApiException implements Exception {
  final String message;

  UserApiException(this.message);

  @override
  String toString() => message;
}

class UserApiUnauthorized extends UserApiException {
  UserApiUnauthorized(super.message);
}
