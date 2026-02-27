// This service talks to the Spring auth endpoints.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/auth_tokens.dart';
import '../models/auth_user.dart';

class AuthApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;

  final String baseUrl;
  final http.Client _client;

  AuthApiService({
    this.baseUrl = defaultBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<(AuthUser user, AuthTokens tokens)> register({
    required String name,
    required String username,
    required String displayName,
    required String avatarUrl,
    required String phoneNumber,
    required String email,
    required String password,
  }) async {
    final response = await _post(
      '/api/v1/auth/register',
      body: <String, dynamic>{
        'name': name,
        'username': username,
        'display_name': displayName,
        'avatar_url': avatarUrl,
        'phone_number': phoneNumber,
        'email': email,
        'password': password,
      },
    );

    final data = _requireData(response);
    final user = _extractUser(data);
    final tokens = _extractTokens(data);
    return (user, tokens);
  }

  Future<(AuthUser user, AuthTokens tokens)> login({
    required String email,
    required String password,
  }) async {
    final response = await _post(
      '/api/v1/auth/login',
      body: <String, dynamic>{
        'email': email,
        'password': password,
      },
    );

    final data = _requireData(response);
    final user = _extractUser(data);
    final tokens = _extractTokens(data);
    return (user, tokens);
  }

  Future<String> refreshAccessToken(String refreshToken) async {
    final response = await _post(
      '/api/v1/auth/refresh',
      body: <String, dynamic>{
        'refresh_token': refreshToken,
      },
    );

    final data = _requireData(response);
    final accessToken = data['access_token'];
    if (accessToken is String && accessToken.isNotEmpty) {
      return accessToken;
    }
    throw AuthApiException('Thiếu access token trong phản hồi làm mới.');
  }

  Future<void> logout({String? accessToken}) async {
    final headers = <String, String>{};
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    await _post(
      '/api/v1/auth/logout',
      body: const <String, dynamic>{},
      extraHeaders: headers,
      expectData: false,
    );
  }

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    await _post(
      '/api/v1/auth/change-password',
      body: <String, dynamic>{
        'email': email,
        'current_password': currentPassword,
        'new_password': newPassword,
      },
      expectData: false,
    );
  }

  Future<void> requestOtp({required String email}) async {
    await _post(
      '/api/v1/auth/request-otp',
      body: <String, dynamic>{
        'email': email,
      },
      expectData: false,
    );
  }

  Future<void> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    await _post(
      '/api/v1/auth/verify-otp',
      body: <String, dynamic>{
        'email': email,
        'otp_code': otpCode,
      },
      expectData: false,
    );
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? extraHeaders,
    bool expectData = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    final response = await _client.post(
      uri,
      headers: headers,
      body: jsonEncode(body),
    );

    final decoded = _decodeBody(response.body);
    if (decoded == null) {
      throw AuthApiException('Phản hồi máy chủ không hợp lệ.');
    }

    final status = decoded['status'];
    final message = decoded['message'];
    if (response.statusCode == 401 || status == 401) {
      throw AuthApiUnauthorized(message?.toString() ?? 'Không được phép.');
    }

    if (response.statusCode >= 400 || status is int && status >= 400) {
      throw AuthApiException(message?.toString() ?? 'Yêu cầu thất bại.');
    }

    if (!expectData) {
      return decoded;
    }

    if (decoded['data'] == null) {
      throw AuthApiException('Thiếu dữ liệu trong phản hồi.');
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
    throw AuthApiException('Dữ liệu phản hồi không hợp lệ.');
  }

  AuthUser _extractUser(Map<String, dynamic> data) {
    final user = data['user'];
    if (user is Map<String, dynamic>) {
      return AuthUser.fromJson(user);
    }
    throw AuthApiException('Thiếu thông tin người dùng trong phản hồi.');
  }

  AuthTokens _extractTokens(Map<String, dynamic> data) {
    final accessToken = data['access_token'];
    final refreshToken = data['refresh_token'];
    if (accessToken is String && refreshToken is String) {
      return AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
    }
    throw AuthApiException('Thiếu token trong phản hồi.');
  }
}

class AuthApiException implements Exception {
  final String message;

  AuthApiException(this.message);

  @override
  String toString() => message;
}

class AuthApiUnauthorized extends AuthApiException {
  AuthApiUnauthorized(super.message);
}
