import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class DeviceApiService {
  static const String defaultBaseUrl = ApiConfig.baseUrl;

  final String baseUrl;
  final http.Client _client;

  DeviceApiService({
    this.baseUrl = defaultBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<void> registerDeviceToken({
    required String accessToken,
    required String fcmToken,
    required String platform,
    String? deviceId,
    String? appVersion,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/devices/register');
    final payload = {
      "fcmToken": fcmToken,
      "platform": platform,
      if (deviceId != null && deviceId.isNotEmpty) "deviceId": deviceId,
      if (appVersion != null && appVersion.isNotEmpty) "appVersion": appVersion,
    };
    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception("HTTP ${response.statusCode}: ${response.body}");
    }
  }
}
